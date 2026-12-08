package handlers

import (
	"errors"
	"fmt"
	"slices"
	"strconv"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/perftest"
	"google.golang.org/protobuf/proto"
)

// metadataOwners is the graphFixture's Source with its two metadata fields
// suggested for its type at the artifact and graph levels, and the owners
// whose boards the cases edit.
type metadataOwners struct {
	graphFixture
	suggested, extra string // field ids: suggested at artifact and graph, not suggested
	artifact, graph  *engine.MetadataOwner
	citation         *engine.MetadataOwner
}

func newMetadataOwners(t *testing.T) metadataOwners {
	t.Helper()
	f := newGraphFixture(t)
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}, &ws)
	sourceType := ws.GetSource().GetSourceTypeId()
	m := metadataOwners{
		graphFixture: f,
		suggested:    newUserField(t, f.dir, f.userID, "Provider"),
		extra:        newUserField(t, f.dir, f.userID, "Line"),
		artifact:     &engine.MetadataOwner{Level: "artifact", Id: f.page1},
		graph:        &engine.MetadataOwner{Level: "graph", Id: f.defaultGraphID},
		citation:     &engine.MetadataOwner{Level: "citation", Id: f.citationID},
	}
	mustRPC(t, AssignTypeField, &engine.AssignTypeFieldRequest{
		ProjectDir: f.dir, TypeId: sourceType, FieldId: m.suggested,
	}, &engine.AssignTypeFieldResponse{})
	return m
}

func TestMetadataOwners(t *testing.T) {
	m := newMetadataOwners(t)
	for name, owner := range map[string]*engine.MetadataOwner{"artifact": m.artifact, "graph": m.graph, "citation": m.citation} {
		t.Run(name, func(t *testing.T) {
			var set engine.SetMetadataResponse
			mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: m.suggested, ValueText: "FamilySearch",
			}, &set)
			if got := metadataByField(set.GetMetadata(), m.suggested); got == nil || got.GetValueText() != "FamilySearch" || !got.GetSuggested() {
				t.Fatalf("set metadata %+v", set.GetMetadata())
			}
			if !slices.Contains(set.GetEffects().GetSourceScopes(), m.sourceID) {
				t.Fatalf("source_scopes %v, want %s", set.GetEffects().GetSourceScopes(), m.sourceID)
			}

			var dismissed engine.DismissMetadataSuggestionResponse
			var setExtra engine.SetMetadataResponse
			mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: m.extra, ValueText: "14",
			}, &setExtra)
			if ids := metadataFieldIDs(withoutFormatRows(setExtra.GetMetadata())); !slices.Equal(ids, []string{m.suggested, m.extra}) {
				t.Fatalf("set extra order %v, want suggested then extra", ids)
			}
			var reordered engine.ReorderMetadataResponse
			mustRPC(t, ReorderMetadata, &engine.ReorderMetadataRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldIds: []string{m.extra, m.suggested},
			}, &reordered)
			if rows := withoutFormatRows(reordered.GetMetadata()); len(rows) != 2 || rows[0].GetField().GetId() != m.extra ||
				!slices.Contains(reordered.GetEffects().GetSourceScopes(), m.sourceID) {
				t.Fatalf("reordered %+v", &reordered)
			}

			var clearedSuggested engine.ClearMetadataResponse
			mustRPC(t, ClearMetadata, &engine.ClearMetadataRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: m.suggested,
			}, &clearedSuggested)
			if got := metadataByField(clearedSuggested.GetMetadata(), m.suggested); got == nil || got.GetHasValue() || !got.GetSuggested() {
				t.Fatalf("cleared suggested field %+v, want an empty suggestion", clearedSuggested.GetMetadata())
			}
			var cleared engine.ClearMetadataResponse
			mustRPC(t, ClearMetadata, &engine.ClearMetadataRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: m.extra,
			}, &cleared)
			if metadataByField(cleared.GetMetadata(), m.extra) != nil {
				t.Fatalf("cleared extra field still listed: %+v", cleared.GetMetadata())
			}
			if !slices.Contains(cleared.GetEffects().GetSourceScopes(), m.sourceID) {
				t.Fatalf("clear source_scopes %v", cleared.GetEffects().GetSourceScopes())
			}

			mustRPC(t, DismissMetadataSuggestion, &engine.DismissMetadataSuggestionRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: m.suggested,
			}, &dismissed)
			for _, e := range dismissed.GetMetadata() {
				if e.GetField().GetId() == m.suggested {
					t.Fatalf("dismissed suggestion still listed: %+v", e)
				}
			}
			if !slices.Contains(dismissed.GetEffects().GetSourceScopes(), m.sourceID) {
				t.Fatalf("dismiss source_scopes %v", dismissed.GetEffects().GetSourceScopes())
			}
		})
	}

	t.Run("a refused url value names its field", func(t *testing.T) {
		link := newField(t, m.dir, m.userID, "Link", "url")
		err := rpc(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: m.dir, UserId: m.userID, Owner: m.artifact, FieldId: link, ValueText: "not a link",
		}, &engine.SetMetadataResponse{})
		if !errors.Is(err, sourcemetadata.ErrInvalid) || !slices.Equal(errParams(t, err), []string{link}) {
			t.Fatalf("got %v, params %v, want params [%s]", err, errParams(t, err), link)
		}
	})

	// Owners the wire refuses: a level with no owner row and a missing owner are
	// sourcemetadata.invalid; a malformed id is request.invalid_id.
	bad := map[string]struct {
		owner *engine.MetadataOwner
		want  error
	}{
		"citation id that names no Citation": {&engine.MetadataOwner{Level: "citation", Id: m.page1}, sourcemetadata.ErrInvalid},
		"empty level":                        {&engine.MetadataOwner{Level: "", Id: m.page1}, sourcemetadata.ErrInvalid},
		"missing owner":                      {nil, sourcemetadata.ErrInvalid},
		"unknown artifact": {&engine.MetadataOwner{Level: "artifact", Id: "01890000-0000-7000-8000-000000000001"},
			sourcemetadata.ErrInvalid},
		"malformed id": {&engine.MetadataOwner{Level: "artifact", Id: "nope"}, errInvalidID},
	}
	for name, tt := range bad {
		t.Run(name, func(t *testing.T) {
			err := rpc(t, SetMetadata, &engine.SetMetadataRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: tt.owner, FieldId: m.suggested, ValueText: "x",
			}, &engine.SetMetadataResponse{})
			if !errors.Is(err, tt.want) {
				t.Fatalf("got %v, want %v", err, tt.want)
			}
		})
	}
}

func TestMetadataValueMarks(t *testing.T) {
	m := newMetadataOwners(t)
	set := func(in *engine.SetMetadataRequest) (*engine.MetadataWorkspaceEntry, error) {
		in.ProjectDir, in.UserId, in.Owner, in.FieldId = m.dir, m.userID, m.artifact, m.suggested
		var out engine.SetMetadataResponse
		if err := rpc(t, SetMetadata, in, &out); err != nil {
			return nil, err
		}
		return metadataByField(out.GetMetadata(), m.suggested), nil
	}

	// The steps run in order: each sets over the value the one before left.
	steps := []struct {
		name  string
		in    *engine.SetMetadataRequest
		check func(t *testing.T, got *engine.MetadataWorkspaceEntry, err error)
	}{
		{"unknown", &engine.SetMetadataRequest{Mark: &engine.ValueMark{Unknown: true}},
			func(t *testing.T, got *engine.MetadataWorkspaceEntry, err error) {
				if err != nil || !got.GetHasValue() || got.GetValueText() != "" || !got.GetMark().GetUnknown() || got.GetMark().GetSupplied() {
					t.Fatalf("unknown = %+v, %v", got, err)
				}
			}},
		{"a set with no mark over the unknown value clears the mark", &engine.SetMetadataRequest{ValueText: "FamilySearch"},
			func(t *testing.T, got *engine.MetadataWorkspaceEntry, err error) {
				if err != nil || got.GetValueText() != "FamilySearch" || got.GetMark() != nil {
					t.Fatalf("no mark = %+v, %v", got, err)
				}
			}},
		{"supplied", &engine.SetMetadataRequest{ValueText: "Topeka", Mark: &engine.ValueMark{Supplied: true}},
			func(t *testing.T, got *engine.MetadataWorkspaceEntry, err error) {
				if err != nil || got.GetValueText() != "Topeka" || !got.GetMark().GetSupplied() || got.GetMark().GetUnknown() {
					t.Fatalf("supplied = %+v, %v", got, err)
				}
			}},
		{"unknown with text stores the text unmarked", &engine.SetMetadataRequest{ValueText: "Topeka", Mark: &engine.ValueMark{Unknown: true}},
			func(t *testing.T, got *engine.MetadataWorkspaceEntry, err error) {
				if err != nil || got.GetValueText() != "Topeka" || got.GetMark() != nil {
					t.Fatalf("unknown with text = %+v, %v", got, err)
				}
			}},
	}
	for _, tt := range steps {
		t.Run(tt.name, func(t *testing.T) {
			got, err := set(tt.in)
			tt.check(t, got, err)
		})
	}

	t.Run("a marked value carries its printed form", func(t *testing.T) {
		put := func(fieldID, text string, mark *engine.ValueMark) *engine.MetadataWorkspaceEntry {
			t.Helper()
			var out engine.SetMetadataResponse
			mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
				ProjectDir: m.dir, UserId: m.userID, Owner: m.artifact, FieldId: fieldID, ValueText: text, Mark: mark,
			}, &out)
			return metadataByField(out.GetMetadata(), fieldID)
		}
		if got := put(m.extra, "", &engine.ValueMark{Unknown: true}); got.GetDisplayText() != "" {
			t.Errorf("unknown with no unknown text: display_text = %q, want empty", got.GetDisplayText())
		}
		entry := metadataByField(boardEntries(t, m.dir, m.artifact), m.suggested)
		mustRPC(t, UpdateMetadataField, &engine.UpdateMetadataFieldRequest{
			ProjectDir: m.dir, UserId: m.userID, FieldId: m.suggested,
			Label: entry.GetField().GetLabel(), DataType: entry.GetField().GetDataType(),
			UnknownText: "n.p.",
		}, &engine.UpdateMetadataFieldResponse{})
		if got := put(m.suggested, "", &engine.ValueMark{Unknown: true}); got.GetDisplayText() != "n.p." {
			t.Errorf("unknown: display_text = %q, want n.p.", got.GetDisplayText())
		}
		if got := put(m.suggested, "Topeka", &engine.ValueMark{Supplied: true}); got.GetDisplayText() != "[Topeka]" {
			t.Errorf("supplied: display_text = %q, want [Topeka]", got.GetDisplayText())
		}
		if got := put(m.suggested, "Topeka", nil); got.GetDisplayText() != "" || got.GetValueText() != "Topeka" {
			t.Errorf("plain: %+v, want no display_text", got)
		}
	})

	t.Run("a board entry's field carries the field's unknown text", func(t *testing.T) {
		entry := metadataByField(boardEntries(t, m.dir, m.artifact), m.suggested)
		mustRPC(t, UpdateMetadataField, &engine.UpdateMetadataFieldRequest{
			ProjectDir: m.dir, UserId: m.userID, FieldId: m.suggested,
			Label: entry.GetField().GetLabel(), DataType: entry.GetField().GetDataType(),
			UnknownText: "n.p.",
		}, &engine.UpdateMetadataFieldResponse{})
		got, err := set(&engine.SetMetadataRequest{Mark: &engine.ValueMark{Unknown: true}})
		if err != nil || got.GetField().GetUnknownText() != "n.p." {
			t.Fatalf("entry field unknown_text = %q, %v", got.GetField().GetUnknownText(), err)
		}
	})
}

// metadataByField is the entry for a field id, or nil.
func metadataByField(entries []*engine.MetadataWorkspaceEntry, fieldID string) *engine.MetadataWorkspaceEntry {
	for _, e := range entries {
		if e.GetField().GetId() == fieldID {
			return e
		}
	}
	return nil
}

// withoutFormatRows is the board without the empty entries only the Source
// type's citation formats put on it (not suggested, no value): the seeded
// type's formats head fields these boards' tests do not set.
func withoutFormatRows(entries []*engine.MetadataWorkspaceEntry) []*engine.MetadataWorkspaceEntry {
	var out []*engine.MetadataWorkspaceEntry
	for _, e := range entries {
		if e.GetSuggested() || e.GetHasValue() || e.GetRequirement() == nil {
			out = append(out, e)
		}
	}
	return out
}

// metadataFieldIDs lists the field ids of a board in its order.
func metadataFieldIDs(entries []*engine.MetadataWorkspaceEntry) []string {
	ids := make([]string, len(entries))
	for i, e := range entries {
		ids[i] = e.GetField().GetId()
	}
	return ids
}

func TestGetMetadataBoard(t *testing.T) {
	m := newMetadataOwners(t)
	mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
		ProjectDir: m.dir, UserId: m.userID, Owner: m.graph, FieldId: m.extra, ValueText: "14",
	}, &engine.SetMetadataResponse{})
	var got engine.GetMetadataBoardResponse
	mustRPC(t, GetMetadataBoard, &engine.GetMetadataBoardRequest{ProjectDir: m.dir, Owner: m.graph}, &got)
	board := got.GetBoard()
	if board.GetOwnerId() != m.defaultGraphID || len(withoutFormatRows(board.GetEntries())) != 2 {
		t.Fatalf("board %+v", board)
	}
	byField := map[string]*engine.MetadataWorkspaceEntry{}
	for _, e := range board.GetEntries() {
		byField[e.GetField().GetId()] = e
	}
	if e := byField[m.suggested]; e == nil || !e.GetSuggested() || e.GetHasValue() {
		t.Errorf("suggested entry %+v", e)
	}
	if e := byField[m.extra]; e == nil || e.GetSuggested() || e.GetValueText() != "14" {
		t.Errorf("extra entry %+v", e)
	}

	t.Run("a Citation's board lists the type's suggestion", func(t *testing.T) {
		e := metadataByField(boardEntries(t, m.dir, m.citation), m.suggested)
		if e == nil || !e.GetSuggested() || e.GetHasValue() {
			t.Fatalf("citation suggested entry %+v", e)
		}
	})

	if err := rpc(t, GetMetadataBoard, &engine.GetMetadataBoardRequest{ProjectDir: m.dir}, &got); !errors.Is(err, sourcemetadata.ErrInvalid) {
		t.Errorf("no owner: %v", err)
	}
}

// latestRevisionTypes lists the entity type and action of every change in the
// project's latest revision, in write order.
func latestRevisionTypes(t *testing.T, dir string) []string {
	t.Helper()
	var out []string
	err := catalogsession.Do(dir, func(c *database.Catalog) error {
		_, changes := dbtest.LatestRevision(t, dbtest.MustDB(t, c))
		for _, ch := range changes {
			out = append(out, ch.EntityType+" "+ch.Action)
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	return out
}

// errParams is the params of the *apperr.Error in err's chain.
func errParams(t *testing.T, err error) []string {
	t.Helper()
	var ae *apperr.Error
	if !errors.As(err, &ae) {
		t.Fatalf("not an apperr: %v", err)
	}
	return ae.Params()
}

// boardEntries is the owner's board entries as GetMetadataBoard reads them.
func boardEntries(t *testing.T, dir string, owner *engine.MetadataOwner) []*engine.MetadataWorkspaceEntry {
	t.Helper()
	var board engine.GetMetadataBoardResponse
	mustRPC(t, GetMetadataBoard, &engine.GetMetadataBoardRequest{ProjectDir: dir, Owner: owner}, &board)
	return board.GetBoard().GetEntries()
}

// assertReplyBoard fails unless got is the owner's board as GetMetadataBoard
// reads it now, entry for entry.
func assertReplyBoard(t *testing.T, dir string, owner *engine.MetadataOwner, got []*engine.MetadataWorkspaceEntry) {
	t.Helper()
	want := boardEntries(t, dir, owner)
	if len(got) != len(want) {
		t.Fatalf("reply board has %d entries, want %d: %+v vs %+v", len(got), len(want), got, want)
	}
	for i := range want {
		if !proto.Equal(got[i], want[i]) {
			t.Fatalf("reply entry %d = %+v, want %+v", i, got[i], want[i])
		}
	}
}

// draftOf is a draft with one value and its layout row at the top.
func draftOf(fieldID, text string) *engine.MetadataDraft {
	return &engine.MetadataDraft{
		Values: []*engine.MetadataValue{{FieldId: fieldID, ValueText: text}},
		Layout: []*engine.MetadataLayoutRow{{FieldId: fieldID, SortOrder: 0}},
	}
}

// TestMetadataBoardsOfferTheTypeList suggests two more fields on the type: the
// Artifact board, the graph board and the Source page's Artifact boards all
// list the type's one list.
func TestMetadataBoardsOfferTheTypeList(t *testing.T) {
	m := newMetadataOwners(t)
	more := newUserField(t, m.dir, m.userID, "Provider URL")
	tree := newUserField(t, m.dir, m.userID, "Tree")
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &ws)
	for _, field := range []string{more, tree} {
		mustRPC(t, AssignTypeField, &engine.AssignTypeFieldRequest{
			ProjectDir: m.dir, TypeId: ws.GetSource().GetSourceTypeId(), FieldId: field,
		}, &engine.AssignTypeFieldResponse{})
	}
	ids := func(entries []*engine.MetadataWorkspaceEntry) []string {
		var out []string
		for _, e := range entries {
			out = append(out, e.GetField().GetId())
		}
		slices.Sort(out)
		return out
	}
	sorted := func(ids ...string) []string { slices.Sort(ids); return ids }
	want := sorted(m.suggested, more, tree)
	for name, owner := range map[string]*engine.MetadataOwner{"artifact": m.artifact, "graph": m.graph} {
		t.Run(name, func(t *testing.T) {
			if got := ids(withoutFormatRows(boardEntries(t, m.dir, owner))); !slices.Equal(got, want) {
				t.Fatalf("board fields %v, want %v", got, want)
			}
		})
	}
	// The Source page's Artifact boards carry the same list.
	var after engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &after)
	for _, board := range after.GetArtifactMetadata() {
		if got := ids(withoutFormatRows(board.GetEntries())); !slices.Equal(got, want) {
			t.Fatalf("Artifact board fields %v, want %v", got, want)
		}
	}
}

// metadataByKey is the entry for the field key, nil when the board holds none.
func metadataByKey(entries []*engine.MetadataWorkspaceEntry, key string) *engine.MetadataWorkspaceEntry {
	for _, e := range entries {
		if e.GetField().GetKey() == key {
			return e
		}
	}
	return nil
}

func TestMetadataBoardRequirements(t *testing.T) {
	dir, userID, _ := sourceFixture(t)
	parishID := newUserField(t, dir, userID, "Parish")
	clerkID := newUserField(t, dir, userID, "Clerk")
	sourceID := researcherSource(t, dir, userID, "Register", &engine.CitationFormats{Full: "{meta.parish}[, {meta.clerk}]."}, parishID, clerkID)
	owner := &engine.MetadataOwner{Level: "source", Id: sourceID}
	board := boardEntries(t, dir, owner)
	parish := metadataByKey(board, "parish")
	if parish == nil || parish.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED ||
		parish.GetRequirement().GetMetElsewhere() || len(parish.GetRequirement().GetAlternatives()) != 0 {
		t.Fatalf("parish %+v, want needed, not met, no alternatives", parish)
	}
	if creator := metadataByKey(board, "clerk"); creator.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_USED {
		t.Fatalf("clerk %+v, want used", creator)
	}
	fieldID := parish.GetField().GetId()
	needed := func(t *testing.T, entries []*engine.MetadataWorkspaceEntry) *engine.MetadataWorkspaceEntry {
		t.Helper()
		e := metadataByField(entries, fieldID)
		if e == nil || e.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED {
			t.Fatalf("reply entry %+v, want the parish, needed", e)
		}
		return e
	}

	var set engine.SetMetadataResponse
	mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
		ProjectDir: dir, UserId: userID, Owner: owner, FieldId: fieldID, ValueText: "Massachusetts",
	}, &set)
	if e := needed(t, set.GetMetadata()); !e.GetHasValue() || e.GetValueText() != "Massachusetts" {
		t.Fatalf("set reply %+v, want the value", e)
	}
	assertReplyBoard(t, dir, owner, set.GetMetadata())

	var reordered engine.ReorderMetadataResponse
	mustRPC(t, ReorderMetadata, &engine.ReorderMetadataRequest{
		ProjectDir: dir, UserId: userID, Owner: owner, FieldIds: []string{fieldID},
	}, &reordered)
	needed(t, reordered.GetMetadata())
	assertReplyBoard(t, dir, owner, reordered.GetMetadata())

	var cleared engine.ClearMetadataResponse
	mustRPC(t, ClearMetadata, &engine.ClearMetadataRequest{
		ProjectDir: dir, UserId: userID, Owner: owner, FieldId: fieldID,
	}, &cleared)
	needed(t, cleared.GetMetadata())
	assertReplyBoard(t, dir, owner, cleared.GetMetadata())

	err := rpc(t, DismissMetadataSuggestion, &engine.DismissMetadataSuggestionRequest{
		ProjectDir: dir, UserId: userID, Owner: owner, FieldId: fieldID,
	}, &engine.DismissMetadataSuggestionResponse{})
	if !errors.Is(err, sourcemetadata.ErrInvalid) || !slices.Equal(errParams(t, err), []string{fieldID}) {
		t.Fatalf("dismissing a needed field = %v, params %v, want sourcemetadata.invalid [%s]", err, errParams(t, err), fieldID)
	}

	var creator engine.DismissMetadataSuggestionResponse
	mustRPC(t, DismissMetadataSuggestion, &engine.DismissMetadataSuggestionRequest{
		ProjectDir: dir, UserId: userID, Owner: owner, FieldId: metadataByKey(board, "clerk").GetField().GetId(),
	}, &creator)
	if metadataByKey(creator.GetMetadata(), "clerk") != nil {
		t.Errorf("a used field's dismissal left it on the board: %+v", creator.GetMetadata())
	}
	assertReplyBoard(t, dir, owner, creator.GetMetadata())
}

// researcherSource is a Source of a new researcher type with the formats (nil
// for none), suggesting the fields in order. The caller makes the fields the
// formats name first, so a seed edit changes no test that uses it.
func researcherSource(t *testing.T, dir, userID, label string, formats *engine.CitationFormats, suggested ...string) string {
	t.Helper()
	var ty engine.CreateSourceTypeResponse
	mustRPC(t, CreateSourceType, &engine.CreateSourceTypeRequest{ProjectDir: dir, UserId: userID, Label: label}, &ty)
	for _, fieldID := range suggested {
		mustRPC(t, AssignTypeField, &engine.AssignTypeFieldRequest{
			ProjectDir: dir, TypeId: ty.GetType().GetId(), FieldId: fieldID,
		}, &engine.AssignTypeFieldResponse{})
	}
	if formats != nil {
		if out := setFormats(t, dir, userID, ty.GetType().GetId(), formats); len(out.GetDiagnostics()) != 0 {
			t.Fatalf("diagnostics %+v", out.GetDiagnostics())
		}
	}
	var src engine.CreateSourceResponse
	mustRPC(t, CreateSource, &engine.CreateSourceRequest{
		ProjectDir: dir, UserId: userID, SourceTypeId: ty.GetType().GetId(), Title: label,
	}, &src)
	return src.GetSource().GetId()
}

// lineLedgerSource is a Source of a new type whose full format reads its line
// number from the nearest level, with the line number suggested and "14" on
// the Source.
func lineLedgerSource(t *testing.T, dir, userID string) (sourceID, lineID string) {
	t.Helper()
	lineID = newUserField(t, dir, userID, "Line number")
	sourceID = researcherSource(t, dir, userID, "Line ledger", &engine.CitationFormats{Full: "{meta.line-number}."}, lineID)
	mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
		ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceID), FieldId: lineID, ValueText: "14",
	}, &engine.SetMetadataResponse{})
	return sourceID, lineID
}

func TestGetDraftMetadataBoard(t *testing.T) {
	dir, userID, _ := sourceFixture(t)
	parishID, linkID := newUserField(t, dir, userID, "Parish"), newField(t, dir, userID, "Link", "url")
	newUserField(t, dir, userID, "Short title")
	register := researcherSource(t, dir, userID, "Register",
		&engine.CitationFormats{Full: "{meta.parish}[; {meta.link}][, {meta.short-title}]."}, parishID, linkID)
	ledger, lineID := lineLedgerSource(t, dir, userID)
	draft := func(parents []*engine.MetadataOwner, level string) ([]*engine.MetadataWorkspaceEntry, error) {
		var out engine.GetDraftMetadataBoardResponse
		err := rpc(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{ProjectDir: dir, Parents: parents, Level: level}, &out)
		return out.GetEntries(), err
	}
	under := func(source string) []*engine.MetadataOwner { return []*engine.MetadataOwner{sourceOwnerProto(source)} }

	t.Run("an Artifact draft of a type with formats", func(t *testing.T) {
		var ws engine.GetSourceWorkspaceResponse
		mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: register}, &ws)
		entries, err := draft(under(register), "artifact")
		if err != nil {
			t.Fatal(err)
		}
		want := listSuggestions(t, dir, ws.GetSource().GetSourceTypeId())
		// The type's suggestions lead, then every other field its formats read,
		// unsuggested: a field with no level heads on every board.
		if len(entries) < len(want) {
			t.Fatalf("%d entries, want at least the type's %d suggestions", len(entries), len(want))
		}
		for i, e := range entries {
			if i < len(want) && (e.GetField().GetId() != want[i].GetField().GetId() || !e.GetSuggested()) {
				t.Errorf("entry %d = %+v, want suggestion %s", i, e, want[i].GetField().GetId())
			}
			if i >= len(want) && (e.GetSuggested() || e.GetRequirement().GetNeed() == engine.CitationNeed_CITATION_NEED_UNSPECIFIED) {
				t.Errorf("entry %d = %+v, want an unsuggested head the formats read", i, e)
			}
			if e.GetHasValue() {
				t.Errorf("entry %d = %+v, want empty", i, e)
			}
		}
		if link := metadataByKey(entries, "link"); link.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_USED {
			t.Errorf("link = %+v, want used", link)
		}
	})
	t.Run("a draft value settles and prints", func(t *testing.T) {
		m := newMetadataOwners(t)
		board := func(v *engine.MetadataValue) *engine.MetadataWorkspaceEntry {
			t.Helper()
			var out engine.GetDraftMetadataBoardResponse
			mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{
				ProjectDir: m.dir, Level: "artifact", Owner: m.artifact,
				Metadata: &engine.MetadataDraft{Values: []*engine.MetadataValue{v}},
			}, &out)
			return metadataByField(out.GetEntries(), m.suggested)
		}
		if got := board(&engine.MetadataValue{FieldId: m.suggested, ValueText: "FamilySearch", Mark: &engine.ValueMark{Unknown: true}}); got.GetMark() != nil || got.GetDisplayText() != "" {
			t.Errorf("text with unknown: %+v, want no mark and no display_text", got)
		}
		if got := board(&engine.MetadataValue{FieldId: m.suggested, Mark: &engine.ValueMark{Unknown: true}}); !got.GetMark().GetUnknown() || !got.GetHasValue() {
			t.Errorf("no text with unknown: %+v, want unknown", got)
		}
		if got := board(&engine.MetadataValue{FieldId: m.suggested, ValueText: "Topeka", Mark: &engine.ValueMark{Supplied: true}}); !got.GetMark().GetSupplied() || got.GetDisplayText() != "[Topeka]" {
			t.Errorf("supplied: %+v, want supplied, [Topeka]", got)
		}
	})
	t.Run("the Source answers a graph's needed field", func(t *testing.T) {
		entries, err := draft(under(ledger), "graph")
		if err != nil {
			t.Fatal(err)
		}
		e := metadataByField(entries, lineID)
		if e == nil || e.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED || !e.GetRequirement().GetMetElsewhere() ||
			len(e.GetRequirement().GetAlternatives()) != 0 {
			t.Errorf("line number = %+v, want needed, met elsewhere (the Source holds it), no alternative", e)
		}
	})
	t.Run("refusals", func(t *testing.T) {
		m := newMetadataOwners(t)
		for name, tt := range map[string]struct {
			parents []*engine.MetadataOwner
			level   string
			want    error
		}{
			"no such Source":                             {under("01890000-0000-7000-8000-000000000001"), "artifact", sourcemetadata.ErrInvalid},
			"source level":                               {under(register), "source", sourcemetadata.ErrInvalid},
			"citation with the graph alone":              {[]*engine.MetadataOwner{m.graph}, "citation", sourcemetadata.ErrInvalid},
			"an empty parent (a nil one marshals empty)": {[]*engine.MetadataOwner{nil}, "artifact", errInvalidID},
			"malformed parent id":                        {under("not-an-id"), "artifact", errInvalidID},
			"unknown level":                              {under(register), "page", sourcemetadata.ErrInvalid},
			"an empty level":                             {under(register), "", sourcemetadata.ErrInvalid},
			"a version 4 parent id":                      {under("01890000-0000-4000-8000-000000000001"), "graph", errInvalidID},
		} {
			if _, err := draft(tt.parents, tt.level); !errors.Is(err, tt.want) {
				t.Errorf("%s: %v, want %v", name, err, tt.want)
			}
		}
	})

	t.Run("a draft laid over its owner", func(t *testing.T) {
		m := newMetadataOwners(t)
		var ws engine.GetSourceWorkspaceResponse
		mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &ws)
		leaf, leaves := newUserField(t, m.dir, m.userID, "Leaf"), newUserField(t, m.dir, m.userID, "Leaves")
		if out := setFormats(t, m.dir, m.userID, ws.GetSource().GetSourceTypeId(), &engine.CitationFormats{Full: "{meta.leaf|meta.leaves}."}); len(out.GetDiagnostics()) != 0 {
			t.Fatalf("diagnostics %+v", out.GetDiagnostics())
		}
		read := func(req *engine.GetDraftMetadataBoardRequest) ([]*engine.MetadataWorkspaceEntry, error) {
			req.ProjectDir = m.dir
			var out engine.GetDraftMetadataBoardResponse
			err := rpc(t, GetDraftMetadataBoard, req, &out)
			return out.GetEntries(), err
		}
		leafOf := func(entries []*engine.MetadataWorkspaceEntry) *engine.MetadataWorkspaceEntry {
			t.Helper()
			e := metadataByField(entries, leaf)
			if e == nil {
				t.Fatalf("no leaf entry in %+v", entries)
			}
			return e
		}

		// AC-1.1: a typed Leaves meets Leaf on a new Citation.
		entries, err := read(&engine.GetDraftMetadataBoardRequest{
			Level: "citation", Parents: []*engine.MetadataOwner{m.graph, m.artifact},
			Metadata: &engine.MetadataDraft{Values: []*engine.MetadataValue{{FieldId: leaves, ValueText: "112"}}},
		})
		if err != nil {
			t.Fatal(err)
		}
		if e := leafOf(entries); e.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED || !e.GetRequirement().GetMetElsewhere() {
			t.Errorf("new Citation leaf = %+v, want needed, met elsewhere", e)
		}
		if e := metadataByField(entries, leaves); e == nil || !e.GetHasValue() || e.GetValueText() != "112" {
			t.Errorf("new Citation leaves = %+v, want valued 112", e)
		}

		// AC-1.2, AC-1.3: an existing Citation, without a draft and with an empty one.
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: m.dir, UserId: m.userID, Owner: m.citation, FieldId: leaves, ValueText: "9",
		}, &engine.SetMetadataResponse{})
		entries, err = read(&engine.GetDraftMetadataBoardRequest{Level: "citation", Owner: m.citation})
		if err != nil {
			t.Fatal(err)
		}
		assertReplyBoard(t, m.dir, m.citation, entries)
		if e := leafOf(entries); !e.GetRequirement().GetMetElsewhere() {
			t.Errorf("stored leaf = %+v, want met elsewhere", e)
		}
		entries, err = read(&engine.GetDraftMetadataBoardRequest{Level: "citation", Owner: m.citation, Metadata: &engine.MetadataDraft{}})
		if err != nil {
			t.Fatal(err)
		}
		if e := leafOf(entries); e.GetRequirement().GetMetElsewhere() {
			t.Errorf("leaf under an empty draft = %+v, want not met", e)
		}

		// AC-1.9: the owner rules.
		for name, req := range map[string]*engine.GetDraftMetadataBoardRequest{
			"owner with parents":   {Level: "citation", Owner: m.citation, Parents: []*engine.MetadataOwner{m.graph, m.artifact}},
			"owner level mismatch": {Level: "graph", Owner: m.citation},
		} {
			if _, err := read(req); !errors.Is(err, sourcemetadata.ErrInvalid) {
				t.Errorf("%s: %v, want sourcemetadata.invalid", name, err)
			}
		}
		if _, err := read(&engine.GetDraftMetadataBoardRequest{Level: "citation", Owner: &engine.MetadataOwner{Level: "citation", Id: "not-an-id"}}); !errors.Is(err, errInvalidID) {
			t.Errorf("malformed owner id: %v, want request.invalid_id", err)
		}
	})
	t.Run("a draft value Apply refuses", func(t *testing.T) {
		m := newMetadataOwners(t)
		link := newField(t, m.dir, m.userID, "Link", "url")
		var out engine.GetDraftMetadataBoardResponse
		err := rpc(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{
			ProjectDir: m.dir, Level: "citation", Parents: []*engine.MetadataOwner{m.graph, m.artifact},
			Metadata: &engine.MetadataDraft{Values: []*engine.MetadataValue{{FieldId: link, ValueText: "not a url"}}},
		}, &out)
		var ae *apperr.Error
		if !errors.Is(err, sourcemetadata.ErrInvalid) || !errors.As(err, &ae) || !slices.Equal(ae.Params(), []string{link}) {
			t.Fatalf("err = %v, want sourcemetadata.invalid naming the link field", err)
		}
	})
}

// TestGetDraftMetadataBoardPerf reads an Artifact's draft board at the map's
// Scale: 30 suggested fields, each valued on the Source and on the Artifact, and
// a draft of 30 other values and 30 layout rows. It logs the read's time.
func TestGetDraftMetadataBoardPerf(t *testing.T) {
	const n = 30
	dir, userID, _ := sourceFixture(t)
	fields := make([]string, n)
	for i := range fields {
		fields[i] = newUserField(t, dir, userID, "Scale field "+strconv.Itoa(i))
	}
	sourceID := researcherSource(t, dir, userID, "Scaled", nil, fields...)
	var values, other []*engine.MetadataValue
	var layout []*engine.MetadataLayoutRow
	for i, f := range fields {
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceID), FieldId: f, ValueText: "source " + strconv.Itoa(i),
		}, &engine.SetMetadataResponse{})
		values = append(values, &engine.MetadataValue{FieldId: f, ValueText: "stored " + strconv.Itoa(i)})
		other = append(other, &engine.MetadataValue{FieldId: f, ValueText: "typed " + strconv.Itoa(i)})
		layout = append(layout, &engine.MetadataLayoutRow{FieldId: f, SortOrder: int32(n - i)})
	}
	var created engine.CreateArtifactResponse
	mustRPC(t, CreateArtifact, &engine.CreateArtifactRequest{
		ProjectDir: dir, UserId: userID, SourceId: sourceID, Label: "Page", Metadata: &engine.MetadataDraft{Values: values},
	}, &created)
	owner := &engine.MetadataOwner{Level: "artifact", Id: created.GetArtifact().GetId()}

	var out engine.GetDraftMetadataBoardResponse
	perftest.Measure(t, fmt.Sprintf("read a draft board of %d suggested fields with their values", n), perftest.Timed{Run: func() {
		out.Reset()
		mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{
			ProjectDir: dir, Level: "artifact", Owner: owner, Metadata: &engine.MetadataDraft{Values: other, Layout: layout},
		}, &out)
	}})
	if len(out.GetEntries()) != n {
		t.Fatalf("%d entries, want %d", len(out.GetEntries()), n)
	}
	for _, e := range out.GetEntries() {
		if !e.GetHasValue() || !strings.HasPrefix(e.GetValueText(), "typed ") || !strings.HasPrefix(e.GetInherited().GetDisplayText(), "source ") {
			t.Fatalf("entry %+v, want the typed value and the Source's inherited", e)
		}
	}
}

// TestParseOwnerNil: a nil owner message is refused, as a nil parent is.
func TestParseOwnerNil(t *testing.T) {
	if _, err := parseOwner(nil); !errors.Is(err, sourcemetadata.ErrInvalid) {
		t.Fatalf("parseOwner(nil) = %v, want sourcemetadata.invalid", err)
	}
}

// TestMetadataBoardAncestors: a Citation's board reads its graph, Artifact and
// Source; a draft Citation board names the graph and Artifact it would sit under.
func TestMetadataBoardAncestors(t *testing.T) {
	m := newMetadataOwners(t)
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &ws)
	lineID := newUserField(t, m.dir, m.userID, "Line number")
	formats := setFormats(t, m.dir, m.userID, ws.GetSource().GetSourceTypeId(), &engine.CitationFormats{Full: "{meta.line-number}."})
	if len(formats.GetDiagnostics()) != 0 {
		t.Fatalf("diagnostics %+v", formats.GetDiagnostics())
	}
	line := func(entries []*engine.MetadataWorkspaceEntry) *engine.MetadataWorkspaceEntry {
		t.Helper()
		e := metadataByField(entries, lineID)
		if e == nil {
			t.Fatalf("no line number entry in %+v", entries)
		}
		return e
	}

	mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
		ProjectDir: m.dir, UserId: m.userID, Owner: m.graph, FieldId: lineID, ValueText: "7",
	}, &engine.SetMetadataResponse{})
	check := func(what string, e *engine.MetadataWorkspaceEntry) {
		t.Helper()
		if e.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED || !e.GetRequirement().GetMetElsewhere() ||
			e.GetInherited().GetDisplayText() != "7" || e.GetInherited().GetOwner().GetLevel() != "graph" {
			t.Fatalf("%s line number = %+v, want needed, met elsewhere, 7 inherited from the graph", what, e)
		}
	}
	check("saved Citation", line(boardEntries(t, m.dir, m.citation)))
	for _, parents := range [][]*engine.MetadataOwner{{m.graph, m.artifact}, {m.artifact, m.graph}} {
		var draft engine.GetDraftMetadataBoardResponse
		mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{ProjectDir: m.dir, Parents: parents, Level: "citation"}, &draft)
		e := line(draft.GetEntries())
		check("draft Citation", e)
		for _, d := range draft.GetEntries() {
			if d.GetHasValue() {
				t.Fatalf("draft entry %+v holds a value", d)
			}
		}
	}

	mustRPC(t, ClearMetadata, &engine.ClearMetadataRequest{
		ProjectDir: m.dir, UserId: m.userID, Owner: m.graph, FieldId: lineID,
	}, &engine.ClearMetadataResponse{})
	if e := line(boardEntries(t, m.dir, m.citation)); e.GetRequirement().GetMetElsewhere() || e.GetInherited() != nil {
		t.Fatalf("cleared line_number = %+v, want not met elsewhere and nothing inherited", e)
	}
}

// TestMetadataBoardListBelow: an Artifact's own value of a field the list form reads is flagged until the Source holds it.
func TestMetadataBoardListBelow(t *testing.T) {
	m := newMetadataOwners(t)
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &ws)
	setFormats(t, m.dir, m.userID, ws.GetSource().GetSourceTypeId(), &engine.CitationFormats{List: "{meta.line}."})
	set := func(owner *engine.MetadataOwner) {
		t.Helper()
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: m.extra, ValueText: "14",
		}, &engine.SetMetadataResponse{})
	}
	set(m.artifact)
	if e := metadataByField(boardEntries(t, m.dir, m.artifact), m.extra); !e.GetListBelow() {
		t.Fatalf("Artifact Line = %+v, want list_below", e)
	}
	set(sourceOwnerProto(m.sourceID))
	if e := metadataByField(boardEntries(t, m.dir, m.artifact), m.extra); e.GetListBelow() {
		t.Fatalf("Artifact Line = %+v, want no list_below once the Source holds it", e)
	}
}

// TestMetadataBoardInherited: the boards below a Source carry the Source's values
// as inherited, printed as a citation prints them; the Source's own board
// carries none.
func TestMetadataBoardInherited(t *testing.T) {
	m := newMetadataOwners(t)
	source := sourceOwnerProto(m.sourceID)
	set := func(owner *engine.MetadataOwner, fieldID, text string, mark *engine.ValueMark) {
		t.Helper()
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: fieldID, ValueText: text, Mark: mark,
		}, &engine.SetMetadataResponse{})
	}
	set(source, m.suggested, "Ancestry", nil)
	set(source, m.extra, "Calder County", nil)

	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &ws)
	for name, boards := range map[string][]*engine.MetadataBoard{"artifact": ws.GetArtifactMetadata(), "graph": ws.GetGraphMetadata()} {
		if len(boards) == 0 {
			t.Fatalf("no %s boards", name)
		}
		for _, b := range boards {
			provider := metadataByField(b.GetEntries(), m.suggested)
			in := provider.GetInherited()
			if in.GetDisplayText() != "Ancestry" || in.GetOwner().GetLevel() != "source" || in.GetOwner().GetId() != m.sourceID ||
				!provider.GetStaysWithoutValue() || provider.GetHasValue() {
				t.Fatalf("%s board provider = %+v, want Ancestry inherited from the Source, kept", name, provider)
			}
			if extra := metadataByField(b.GetEntries(), m.extra); extra != nil {
				t.Fatalf("%s board holds the Source's extra: %+v", name, extra)
			}
		}
	}
	if sb := boardEntries(t, m.dir, source); len(sb) == 0 {
		t.Fatal("no Source board")
	} else {
		for _, e := range sb {
			if e.GetInherited() != nil {
				t.Fatalf("Source entry %+v inherits", e)
			}
		}
	}

	set(source, m.suggested, "Calder County", &engine.ValueMark{Supplied: true})
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &ws)
	if in := metadataByField(ws.GetArtifactMetadata()[0].GetEntries(), m.suggested).GetInherited(); in.GetDisplayText() != "[Calder County]" || !in.GetMark().GetSupplied() {
		t.Fatalf("a supplied Source value inherits as %+v, want [Calder County] marked supplied", in)
	}

	url := newField(t, m.dir, m.userID, "Link", "url")
	census := researcherSource(t, m.dir, m.userID, "Register", nil, url)
	censusOwner := sourceOwnerProto(census)
	set(censusOwner, url, "https://example.org/calder/1880", nil)
	for _, level := range []string{"artifact", "graph"} {
		var draft engine.GetDraftMetadataBoardResponse
		mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{ProjectDir: m.dir, Parents: []*engine.MetadataOwner{censusOwner}, Level: level}, &draft)
		e := metadataByKey(draft.GetEntries(), "link")
		if e.GetInherited().GetDisplayText() != "https://example.org/calder/1880" || e.GetInherited().GetOpenHref() == "" ||
			e.GetInherited().GetOwner().GetId() != census || !e.GetStaysWithoutValue() {
			t.Fatalf("%s draft url = %+v, want the Source's link inherited", level, e)
		}
	}

	// A value past the board limit is cut for display and sent with no link: a link is never cut.
	long := "https://example.org/" + strings.Repeat("a", citationformat.MaxDisplayBytes)
	set(censusOwner, url, long, nil)
	var draft engine.GetDraftMetadataBoardResponse
	mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{ProjectDir: m.dir, Parents: []*engine.MetadataOwner{censusOwner}, Level: "artifact"}, &draft)
	if in := metadataByKey(draft.GetEntries(), "link").GetInherited(); in.GetOpenHref() != "" || len(in.GetDisplayText()) != citationformat.MaxDisplayBytes {
		t.Fatalf("a url past the limit inherits as %d bytes with a %d-byte link, want %d bytes and no link",
			len(in.GetDisplayText()), len(in.GetOpenHref()), citationformat.MaxDisplayBytes)
	}
}

// TestSetMetadataReportsInheritedValues: a Source's metadata value write reports
// the inherited_values read for that Source; an Artifact's does not.
func TestSetMetadataReportsInheritedValues(t *testing.T) {
	m := newMetadataOwners(t)
	reads := func(owner *engine.MetadataOwner) []*engine.WriteEffectsRead {
		var set engine.SetMetadataResponse
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: m.dir, UserId: m.userID, Owner: owner, FieldId: m.suggested, ValueText: "Ancestry",
		}, &set)
		var out []*engine.WriteEffectsRead
		for _, r := range set.GetEffects().GetReads() {
			if r.GetRead() == "inherited_values" {
				out = append(out, r)
			}
		}
		return out
	}
	if got := reads(sourceOwnerProto(m.sourceID)); len(got) != 1 || !slices.Equal(got[0].GetIds(), []string{m.sourceID}) {
		t.Fatalf("a Source write reports %v, want inherited_values for %s", got, m.sourceID)
	}
	if got := reads(m.artifact); len(got) != 0 {
		t.Fatalf("an Artifact write reports %v, want no inherited_values", got)
	}
}

// TestMetadataDraftMarks saves an Artifact sheet's draft over stored marks, as
// Swift does once it sends back each mark it read.
func TestMetadataDraftMarks(t *testing.T) {
	m := newMetadataOwners(t)
	provider := m.suggested
	setMetadata := func(text string, mark *engine.ValueMark) {
		t.Helper()
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: m.dir, UserId: m.userID, Owner: m.artifact, FieldId: provider, ValueText: text, Mark: mark,
		}, &engine.SetMetadataResponse{})
	}
	update := func(label string, draft *engine.MetadataDraft) []*engine.MetadataWorkspaceEntry {
		t.Helper()
		var out engine.UpdateArtifactResponse
		mustRPC(t, UpdateArtifact, &engine.UpdateArtifactRequest{
			ProjectDir: m.dir, UserId: m.userID, ArtifactId: m.page1, Label: label, Metadata: draft,
		}, &out)
		return out.GetMetadata()
	}

	t.Run("an unknown value saved back with its mark stays unknown", func(t *testing.T) {
		setMetadata("", &engine.ValueMark{Unknown: true})
		got := metadataByField(update("Front", &engine.MetadataDraft{
			Values: []*engine.MetadataValue{{FieldId: provider, Mark: &engine.ValueMark{Unknown: true}}},
		}), provider)
		if !got.GetHasValue() || got.GetValueText() != "" || !got.GetMark().GetUnknown() {
			t.Fatalf("provider = %+v", got)
		}
	})

	t.Run("a supplied value stays supplied beside a plain one", func(t *testing.T) {
		setMetadata("Ancestry", &engine.ValueMark{Supplied: true})
		entries := update("Front", &engine.MetadataDraft{
			Values: []*engine.MetadataValue{
				{FieldId: provider, ValueText: "Ancestry", Mark: &engine.ValueMark{Supplied: true}},
				{FieldId: m.extra, ValueText: "12"},
			},
		})
		p, roll := metadataByField(entries, provider), metadataByField(entries, m.extra)
		if p.GetValueText() != "Ancestry" || !p.GetMark().GetSupplied() || roll.GetValueText() != "12" || roll.GetMark() != nil {
			t.Fatalf("provider = %+v, line = %+v", p, roll)
		}
	})

	t.Run("an unknown mark with text settles to the text, unmarked", func(t *testing.T) {
		got := metadataByField(update("Front", &engine.MetadataDraft{
			Values: []*engine.MetadataValue{{FieldId: provider, ValueText: "FamilySearch", Mark: &engine.ValueMark{Unknown: true}}},
		}), provider)
		if got.GetValueText() != "FamilySearch" || got.GetMark() != nil {
			t.Fatalf("provider = %+v", got)
		}
	})
}

// TestGetDraftMetadataBoardNewSource: a new Source's board is laid out against
// the type the request names, starting from a seed Source's metadata, with the
// date requirement of the type's formats.
func TestGetDraftMetadataBoardNewSource(t *testing.T) {
	dir, userID, _ := sourceFixture(t)
	id := seededSourceOfType(t, dir, userID, "newspaper_item")
	owner := sourceOwnerProto(id)
	publishedIn := metadataByKey(boardEntries(t, dir, owner), "published_in").GetField().GetId()
	place := metadataByKey(boardEntries(t, dir, owner), "publication_place").GetField().GetId()
	mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
		ProjectDir: dir, UserId: userID, Owner: owner, FieldId: publishedIn, ValueText: "Medicine Hat News",
	}, &engine.SetMetadataResponse{})
	mustRPC(t, DismissMetadataSuggestion, &engine.DismissMetadataSuggestionRequest{
		ProjectDir: dir, UserId: userID, Owner: owner, FieldId: place,
	}, &engine.DismissMetadataSuggestionResponse{})
	newspaper, book := seededTypeID(t, dir, "newspaper_item"), seededTypeID(t, dir, "book")

	t.Run("AC-1.1 a seeded Book", func(t *testing.T) {
		var out engine.GetDraftMetadataBoardResponse
		mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{
			ProjectDir: dir, Level: "source", SourceTypeId: book, SeedSourceId: id,
		}, &out)
		if e := metadataByKey(out.GetEntries(), "published_in"); e == nil || !e.GetHasValue() || e.GetValueText() != "Medicine Hat News" {
			t.Errorf("published_in = %+v", e)
		}
		if e := metadataByKey(out.GetEntries(), "author"); e == nil || e.GetHasValue() || !e.GetSuggested() {
			t.Errorf("author = %+v, want suggested and empty", e)
		}
		if e := metadataByKey(out.GetEntries(), "publication_place"); e != nil {
			t.Errorf("the dismissed publication_place is on the board: %+v", e)
		}
	})
	t.Run("AC-1.4 the date requirement", func(t *testing.T) {
		var out engine.GetDraftMetadataBoardResponse
		mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{
			ProjectDir: dir, Level: "source", SourceTypeId: newspaper,
		}, &out)
		if out.GetDateRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED {
			t.Fatalf("date requirement = %+v, want needed", out.GetDateRequirement())
		}
	})
	t.Run("a type change keeps the draft's values", func(t *testing.T) {
		dir, userID, _ := sourceFixture(t)
		id := seededSourceOfType(t, dir, userID, "newspaper_item")
		owner := sourceOwnerProto(id)
		entries := boardEntries(t, dir, owner)
		for key, text := range map[string]string{"published_in": "Medicine Hat News", "page": "3", "column": "2"} {
			mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
				ProjectDir: dir, UserId: userID, Owner: owner, FieldId: metadataByKey(entries, key).GetField().GetId(), ValueText: text,
			}, &engine.SetMetadataResponse{})
		}
		mustRPC(t, DismissMetadataSuggestion, &engine.DismissMetadataSuggestionRequest{
			ProjectDir: dir, UserId: userID, Owner: owner, FieldId: metadataByKey(entries, "publication_place").GetField().GetId(),
		}, &engine.DismissMetadataSuggestionResponse{})
		publishedIn, page := metadataByKey(entries, "published_in").GetField().GetId(), metadataByKey(entries, "page").GetField().GetId()
		var out engine.GetDraftMetadataBoardResponse
		mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{
			ProjectDir: dir, Level: "source", SourceTypeId: seededTypeID(t, dir, "book"), SeedSourceId: id,
			Metadata: &engine.MetadataDraft{
				Values: []*engine.MetadataValue{{FieldId: publishedIn, ValueText: "Medicine Hat News"}, {FieldId: page, ValueText: "7"}},
				Layout: []*engine.MetadataLayoutRow{{FieldId: publishedIn, SortOrder: 0}, {FieldId: page, SortOrder: 1}},
			},
		}, &out)
		var valued []string
		for _, e := range out.GetEntries() {
			if e.GetHasValue() {
				valued = append(valued, e.GetField().GetKey()+"="+e.GetValueText())
			}
		}
		if want := []string{"published_in=Medicine Hat News", "page=7"}; !slices.Equal(valued, want) {
			t.Errorf("entries with a value = %v, want %v", valued, want)
		}
		for _, key := range []string{"author", "publisher"} {
			if e := metadataByKey(out.GetEntries(), key); e == nil || e.GetHasValue() {
				t.Errorf("%s = %+v, want present with no value", key, e)
			}
		}
		if e := metadataByKey(out.GetEntries(), "author"); e.GetRequirement().GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED {
			t.Errorf("author requirement = %+v, want needed", e.GetRequirement())
		}
		for _, key := range []string{"column", "publication_place"} {
			if e := metadataByKey(out.GetEntries(), key); e != nil {
				t.Errorf("%s is on the board: %+v", key, e)
			}
		}
	})
	t.Run("AC-1.6 refusals", func(t *testing.T) {
		for name, tt := range map[string]struct {
			req  *engine.GetDraftMetadataBoardRequest
			want error
		}{
			"a seed with no type":            {&engine.GetDraftMetadataBoardRequest{Level: "source", SeedSourceId: id}, sourcemetadata.ErrInvalid},
			"a date with no type":            {&engine.GetDraftMetadataBoardRequest{Level: "source", Date: &engine.DateValueInput{Kind: "point", StartYear: proto.Int32(1890)}}, sourcemetadata.ErrInvalid},
			"a malformed type id":            {&engine.GetDraftMetadataBoardRequest{Level: "source", SourceTypeId: "not-an-id"}, errInvalidID},
			"a new Source at artifact":       {&engine.GetDraftMetadataBoardRequest{Level: "artifact", SourceTypeId: book, Parents: []*engine.MetadataOwner{owner}}, sourcemetadata.ErrInvalid},
			"a missing type":                 {&engine.GetDraftMetadataBoardRequest{Level: "source", SourceTypeId: "01890000-0000-7000-8000-000000000001"}, sourcemetadata.ErrInvalid},
			"a missing seed":                 {&engine.GetDraftMetadataBoardRequest{Level: "source", SourceTypeId: book, SeedSourceId: "01890000-0000-7000-8000-000000000001"}, sourcemetadata.ErrInvalid},
			"neither a new Source nor owner": {&engine.GetDraftMetadataBoardRequest{Level: "source"}, sourcemetadata.ErrInvalid},
		} {
			tt.req.ProjectDir = dir
			if _, err := GetDraftMetadataBoard(marshalProto(t, tt.req)); !errors.Is(err, tt.want) {
				t.Errorf("%s: err = %v, want %v", name, err, tt.want)
			}
		}
	})
}

// TestGetDraftMetadataBoardSeedPerf: a new Source's board over a seed Source of
// 60 valued fields and a draft of 60 others is one read.
func TestGetDraftMetadataBoardSeedPerf(t *testing.T) {
	const n = 60
	dir, userID, _ := sourceFixture(t)
	fields := make([]string, n)
	for i := range fields {
		fields[i] = newUserField(t, dir, userID, "Scale field "+strconv.Itoa(i))
	}
	sourceID := researcherSource(t, dir, userID, "Scaled", nil, fields...)
	var typed []*engine.MetadataValue
	var layout []*engine.MetadataLayoutRow
	for i, f := range fields {
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceID), FieldId: f, ValueText: "source " + strconv.Itoa(i),
		}, &engine.SetMetadataResponse{})
		typed = append(typed, &engine.MetadataValue{FieldId: f, ValueText: "typed " + strconv.Itoa(i)})
		layout = append(layout, &engine.MetadataLayoutRow{FieldId: f, SortOrder: int32(n - i)})
	}
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: sourceID}, &ws)

	var out engine.GetDraftMetadataBoardResponse
	perftest.Measure(t, fmt.Sprintf("read a new Source's board of %d suggested fields over a seed", n), perftest.Timed{Run: func() {
		out.Reset()
		mustRPC(t, GetDraftMetadataBoard, &engine.GetDraftMetadataBoardRequest{
			ProjectDir: dir, Level: "source", SourceTypeId: ws.GetSource().GetSourceTypeId(), SeedSourceId: sourceID,
			Metadata: &engine.MetadataDraft{Values: typed, Layout: layout},
		}, &out)
	}})
	if len(out.GetEntries()) != n {
		t.Fatalf("%d entries, want %d", len(out.GetEntries()), n)
	}
	for _, e := range out.GetEntries() {
		if !e.GetHasValue() || !strings.HasPrefix(e.GetValueText(), "typed ") {
			t.Fatalf("entry %+v, want the draft's value", e)
		}
	}
}
