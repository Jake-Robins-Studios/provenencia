package handlers

import (
	"cmp"
	"errors"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/google/uuid"
	"google.golang.org/protobuf/proto"
)

func TestListSources(t *testing.T) {
	runRPC(t, ListSources, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "empty then create",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _ := sourceFixture(t)
				return &engine.ListSourcesRequest{ProjectDir: dir}
			},
			want: &engine.ListSourcesResponse{},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 0 {
					t.Fatalf("want empty got %d", len(list.Sources))
				}
			},
		},
		{
			name: "has_artifact false then true after create",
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
				lout, err := ListSources(marshalProto(t, &engine.ListSourcesRequest{ProjectDir: dir}))
				if err != nil {
					t.Fatal(err)
				}
				var before engine.ListSourcesResponse
				if err := proto.Unmarshal(lout, &before); err != nil {
					t.Fatal(err)
				}
				if len(before.Sources) != 1 || before.Sources[0].GetHasArtifact() {
					t.Fatalf("want has_artifact false got %+v", before.Sources)
				}
				if _, err := CreateArtifact(marshalProto(t, &engine.CreateArtifactRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Label: "Scan",
				})); err != nil {
					t.Fatal(err)
				}
				return &engine.ListSourcesRequest{ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 || !list.Sources[0].GetHasArtifact() {
					t.Fatalf("want has_artifact true got %+v", list.Sources)
				}
			},
		},
		{
			name: "date and sort key",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				dates := []struct {
					title string
					date  *engine.DateValueInput
				}{
					{"1881", pointDate(1881, 0, 0)},
					{"aft. 29 Mar 2011", qualifiedDate(datevalue.QualifierAFT, 2011, 3, 29)},
					{"undated", nil},
					{"1879", pointDate(1879, 0, 0)},
					{"bef. 1880", qualifiedDate(datevalue.QualifierBEF, 1880, 0, 0)},
					{"phrase", &engine.DateValueInput{Kind: datevalue.KindPoint, Phrase: "in the reign of Victoria"}},
					{"29 Mar 2011", pointDate(2011, 3, 29)},
					{"1880", pointDate(1880, 0, 0)},
					{"bef. 29 Mar 2011", qualifiedDate(datevalue.QualifierBEF, 2011, 3, 29)},
				}
				for _, d := range dates {
					var created engine.CreateSourceResponse
					mustRPC(t, CreateSource, &engine.CreateSourceRequest{
						ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: d.title,
					}, &created)
					if d.date != nil {
						mustRPC(t, SetSourceDate, &engine.SetSourceDateRequest{
							ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Date: d.date,
						}, &engine.SetSourceDateResponse{})
					}
				}
				return &engine.ListSourcesRequest{ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				byKey := slices.Clone(list.Sources)
				slices.SortStableFunc(byKey, func(a, b *engine.Source) int {
					switch {
					case a.DateSortKey == nil && b.DateSortKey == nil:
						return 0
					case a.DateSortKey == nil:
						return 1
					case b.DateSortKey == nil:
						return -1
					}
					return cmp.Compare(*a.DateSortKey, *b.DateSortKey)
				})
				var titles []string
				for _, src := range byKey {
					titles = append(titles, src.GetTitle())
					if src.GetTitle() == "undated" && (src.GetDate() != nil || src.DateSortKey != nil) {
						t.Fatalf("undated source %+v", src)
					}
					if src.GetTitle() == "phrase" && (src.GetDate().GetPhrase() == "" || src.DateSortKey != nil) {
						t.Fatalf("phrase-only source %+v", src)
					}
					if !src.GetIsPublic() {
						t.Fatalf("%s is not public", src.GetTitle())
					}
				}
				want := []string{
					"1879", "bef. 1880", "1880", "1881", "bef. 29 Mar 2011", "29 Mar 2011", "aft. 29 Mar 2011",
				}
				if !slices.Equal(titles[:len(want)], want) {
					t.Fatalf("date order %v, want %v first", titles, want)
				}
			},
		},
		{
			name: "cover thumbnail with a damaged type has no path",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				mustRPC(t, SetSourceCover, &engine.SetSourceCoverRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID,
					CoverMode: "artifact", PrimaryArtifactId: f.artifactID,
				}, &engine.SetSourceCoverResponse{})
				var before engine.ListSourcesResponse
				mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: f.dir}, &before)
				if len(before.Sources) != 1 || before.Sources[0].GetThumbnailRelPath() == "" {
					t.Fatalf("want a cover thumbnail before the damage, got %+v", before.Sources)
				}
				damageCatalog(t, f.dir, `UPDATE files SET media_type = 'application/x-sh'
					WHERE id IN (SELECT derived_file_id FROM file_derivatives)`)
				return &engine.ListSourcesRequest{ProjectDir: f.dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 || list.Sources[0].GetThumbnailRelPath() != "" {
					t.Fatalf("want an empty thumbnail_rel_path, got %+v", list.Sources)
				}
			},
		},
		{
			name: "cover thumbnail with a checksum that does not parse has no path",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				mustRPC(t, SetSourceCover, &engine.SetSourceCoverRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID,
					CoverMode: "artifact", PrimaryArtifactId: f.artifactID,
				}, &engine.SetSourceCoverResponse{})
				var before engine.ListSourcesResponse
				mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: f.dir}, &before)
				if len(before.Sources) != 1 || before.Sources[0].GetThumbnailRelPath() == "" {
					t.Fatalf("want a cover thumbnail before the damage, got %+v", before.Sources)
				}
				damageCatalog(t, f.dir, `UPDATE files SET checksum_sha256 = 'not-a-checksum'
					WHERE id IN (SELECT derived_file_id FROM file_derivatives)`)
				return &engine.ListSourcesRequest{ProjectDir: f.dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var list engine.ListSourcesResponse
				if err := proto.Unmarshal(out, &list); err != nil {
					t.Fatal(err)
				}
				if len(list.Sources) != 1 || list.Sources[0].GetThumbnailRelPath() != "" {
					t.Fatalf("want an empty thumbnail_rel_path, got %+v", list.Sources)
				}
			},
		},
	})
}

func TestCreateSourceAndWorkspace(t *testing.T) {
	runRPC(t, CreateSource, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "rejects empty user id",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, typeID := sourceFixture(t)
				return &engine.CreateSourceRequest{
					ProjectDir:   dir,
					UserId:       "",
					SourceTypeId: typeID,
					Title:        "Orphan",
				}
			},
			wantErr:   true,
			wantErrIs: errInvalidUserID,
		},
		{
			name: "creates source",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				return &engine.CreateSourceRequest{
					ProjectDir:   dir,
					UserId:       userID,
					SourceTypeId: typeID,
					Title:        "Passport",
					Description:  "1948",
				}
			},
			want: nil,
			after: func(t *testing.T, out []byte, req proto.Message) {
				var created engine.CreateSourceResponse
				if err := proto.Unmarshal(out, &created); err != nil {
					t.Fatal(err)
				}
				if created.Source.GetTitle() != "Passport" || created.Source.GetDescription() != "1948" {
					t.Fatalf("%+v", created.Source)
				}
				if created.Effects.GetRevision() <= 0 || !slices.Contains(created.Effects.GetSourceScopes(), created.Source.GetId()) {
					t.Fatalf("effects %+v", created.Effects)
				}
				cr := req.(*engine.CreateSourceRequest)
				assertLatestAuditAction(t, cr.ProjectDir, "create_source")
				wsOut, err := GetSourceWorkspace(marshalProto(t, &engine.GetSourceWorkspaceRequest{
					ProjectDir: cr.ProjectDir,
					SourceId:   created.Source.Id,
				}))
				if err != nil {
					t.Fatal(err)
				}
				var ws engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(wsOut, &ws); err != nil {
					t.Fatal(err)
				}
				if ws.Source.GetTitle() != "Passport" {
					t.Fatalf("%+v", ws.Source)
				}
			},
		},
	})

	create := func(t *testing.T, dir, userID, typeID string, date *engine.DateValueInput, private bool, mark *engine.ValueMark) (*engine.CreateSourceResponse, error) {
		t.Helper()
		var resp engine.CreateSourceResponse
		err := rpc(t, CreateSource, &engine.CreateSourceRequest{
			ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Register", Date: date, IsPrivate: private, DateMark: mark,
		}, &resp)
		return &resp, err
	}
	workspace := func(t *testing.T, dir, id string) *engine.Source {
		t.Helper()
		var ws engine.GetSourceWorkspaceResponse
		mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}, &ws)
		return ws.Source
	}
	t.Run("undated and public", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, typeID := sourceFixture(t)
		resp, err := create(t, dir, userID, typeID, nil, false, nil)
		if err != nil {
			t.Fatal(err)
		}
		src := workspace(t, dir, resp.Source.Id)
		if !src.GetIsPublic() || src.GetDate() != nil {
			t.Fatalf("workspace source %+v", src)
		}
		got := latestRevisionTypes(t, dir)
		slices.Sort(got)
		if want := []string{"evidence_graph create", "source create"}; !slices.Equal(got, want) {
			t.Fatalf("changes %v want %v", got, want)
		}
	})
	t.Run("dated and private", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, typeID := sourceFixture(t)
		resp, err := create(t, dir, userID, typeID, pointDate(1880, 0, 0), true, nil)
		if err != nil {
			t.Fatal(err)
		}
		if resp.Source.GetIsPublic() || resp.Source.GetDate().GetStartYear() != 1880 || resp.Source.DateSortKey == nil {
			t.Fatalf("response source %+v", resp.Source)
		}
		src := workspace(t, dir, resp.Source.Id)
		if src.GetIsPublic() || src.GetDate().GetStartYear() != 1880 || src.DateSortKey == nil {
			t.Fatalf("workspace source %+v", src)
		}
		assertLatestAuditAction(t, dir, "create_source")
		got := latestRevisionTypes(t, dir)
		slices.Sort(got)
		want := []string{"date_value create", "evidence_graph create", "source create", "source update"}
		if !slices.Equal(got, want) {
			t.Fatalf("changes %v want %v", got, want)
		}
		err = catalogsession.Do(dir, func(c *database.Catalog) error {
			_, changes := dbtest.LatestRevision(t, dbtest.MustDB(t, c))
			if got := changes[0].Fields["is_public"].New; changes[0].EntityType != "source" || got != float64(0) {
				t.Fatalf("source create fields %+v", changes[0].Fields)
			}
			return nil
		})
		if err != nil {
			t.Fatal(err)
		}
	})
	t.Run("range", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, typeID := sourceFixture(t)
		start, end := int32(1879), int32(1880)
		resp, err := create(t, dir, userID, typeID, &engine.DateValueInput{Kind: datevalue.KindRange, StartYear: &start, EndYear: &end}, false, nil)
		if err != nil {
			t.Fatal(err)
		}
		d := workspace(t, dir, resp.Source.Id).GetDate()
		if d.GetKind() != datevalue.KindRange || d.GetStartYear() != 1879 || d.GetEndYear() != 1880 {
			t.Fatalf("date %+v", d)
		}
	})
	t.Run("a sent date mark is stored", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, typeID := sourceFixture(t)
		resp, err := create(t, dir, userID, typeID, pointDate(1880, 0, 0), false, &engine.ValueMark{Supplied: true})
		if err != nil {
			t.Fatal(err)
		}
		if !resp.Source.GetDateMark().GetSupplied() || !workspace(t, dir, resp.Source.Id).GetDateMark().GetSupplied() {
			t.Fatalf("response source %+v", resp.Source)
		}
	})
	t.Run("blank kind is undated", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, typeID := sourceFixture(t)
		resp, err := create(t, dir, userID, typeID, &engine.DateValueInput{}, false, nil)
		if err != nil {
			t.Fatal(err)
		}
		if workspace(t, dir, resp.Source.Id).GetDate() != nil || countCatalogRows(t, dir, "date_values") != 0 {
			t.Fatal("a blank kind stored a date")
		}
	})
	t.Run("invalid date creates nothing", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, typeID := sourceFixture(t)
		rev := latestRevision(t, dir)
		var before engine.ListSourcesResponse
		mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: dir}, &before)
		_, err := create(t, dir, userID, typeID, pointDate(1880, 13, 0), false, nil)
		if !errors.Is(err, datevalue.ErrInvalid) {
			t.Fatalf("err = %v want datevalue.ErrInvalid", err)
		}
		var after engine.ListSourcesResponse
		mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: dir}, &after)
		if latestRevision(t, dir) != rev || len(after.Sources) != len(before.Sources) {
			t.Fatalf("revision %d -> %d, sources %d -> %d", rev, latestRevision(t, dir), len(before.Sources), len(after.Sources))
		}
	})
}

func TestSourceNotes(t *testing.T) {
	runRPC(t, AddSourceNote, []rpcTest{
		{
			name: "add update delete note",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID := sourceFixture(t)
				cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
					ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Book",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var created engine.CreateSourceResponse
				if err := proto.Unmarshal(cout, &created); err != nil {
					t.Fatal(err)
				}
				return &engine.AddSourceNoteRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Body: "First",
				}
			},
			want: nil,
			after: func(t *testing.T, out []byte, req proto.Message) {
				var added engine.AddSourceNoteResponse
				if err := proto.Unmarshal(out, &added); err != nil {
					t.Fatal(err)
				}
				if added.Note.GetBody() != "First" {
					t.Fatalf("%+v", added.Note)
				}
				ar := req.(*engine.AddSourceNoteRequest)
				uout, err := UpdateSourceNote(marshalProto(t, &engine.UpdateSourceNoteRequest{
					ProjectDir: ar.ProjectDir, UserId: ar.UserId, NoteId: added.Note.Id, Body: "Revised",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var updated engine.UpdateSourceNoteResponse
				if err := proto.Unmarshal(uout, &updated); err != nil {
					t.Fatal(err)
				}
				if updated.Note.GetBody() != "Revised" {
					t.Fatalf("%+v", updated.Note)
				}
				if _, err := DeleteSourceNote(marshalProto(t, &engine.DeleteSourceNoteRequest{
					ProjectDir: ar.ProjectDir, UserId: ar.UserId, NoteId: added.Note.Id,
				})); err != nil {
					t.Fatal(err)
				}
			},
		},
	})
}

// metadataSetFixture creates a source and returns a request skeleton targeting
// the first seeded field of the wanted data type ("text" | "url").
// sourceOwnerProto is the wire owner of a Source's metadata board.
func sourceOwnerProto(id string) *engine.MetadataOwner {
	return &engine.MetadataOwner{Level: string(vocabkey.LevelSource), Id: id}
}

func metadataSetFixture(t *testing.T, dataType string) *engine.SetMetadataRequest {
	t.Helper()
	dir, userID, typeID := sourceFixture(t)
	cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
		ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Book",
	}))
	if err != nil {
		t.Fatal(err)
	}
	var created engine.CreateSourceResponse
	if err := proto.Unmarshal(cout, &created); err != nil {
		t.Fatal(err)
	}
	fout, err := ListMetadataFields(marshalProto(t, &engine.ListMetadataFieldsRequest{ProjectDir: dir}))
	if err != nil {
		t.Fatal(err)
	}
	var fields engine.ListMetadataFieldsResponse
	if err := proto.Unmarshal(fout, &fields); err != nil {
		t.Fatal(err)
	}
	var fieldID string
	for _, f := range fields.Fields {
		if f.DataType == dataType {
			fieldID = f.Id
			break
		}
	}
	if fieldID == "" {
		t.Fatalf("no seeded %s field", dataType)
	}
	return &engine.SetMetadataRequest{
		ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(created.Source.Id), FieldId: fieldID,
	}
}

// urlMetadataSetFixture is metadataSetFixture aimed at a new url-typed field
// (the seeded fields are all text).
func urlMetadataSetFixture(t *testing.T) *engine.SetMetadataRequest {
	t.Helper()
	req := metadataSetFixture(t, "text")
	req.FieldId = newField(t, req.ProjectDir, req.UserId, "Catalogue URL", "url")
	return req
}

func unmarshalSetMetadataEntry(t *testing.T, raw []byte) *engine.MetadataWorkspaceEntry {
	t.Helper()
	var resp engine.SetMetadataResponse
	if err := proto.Unmarshal(raw, &resp); err != nil {
		t.Fatal(err)
	}
	// The response is the owner's whole board; these cases write one value.
	for _, e := range resp.GetMetadata() {
		if e.GetHasValue() {
			return e
		}
	}
	t.Fatal("no valued entry in the board")
	return nil
}

// damagedThumbnail reads f's Source page once, so its Artifact has a stored
// thumbnail, and returns that thumbnail's path.
func damagedThumbnail(t *testing.T, f pngSource) string {
	t.Helper()
	var before engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}, &before)
	if len(before.Artifacts) != 1 || before.Artifacts[0].GetThumbnailRelPath() == "" {
		t.Fatalf("want an Artifact thumbnail before the damage, got %+v", before.Artifacts)
	}
	return before.Artifacts[0].GetThumbnailRelPath()
}

func TestGetSourceWorkspace(t *testing.T) {
	var artifactBoardOwner string                   // the Artifact the "artifact boards" case valued
	var graphBoardOwner, graphBoardSuggested string // the graph and field the "graph boards" case valued
	var workspaceDamage string                      // the Artifact thumbnail path read before a File row was damaged
	runRPC(t, GetSourceWorkspace, []rpcTest{
		{
			name: "unknown source is not found",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _ := sourceFixture(t)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: "01890000-0000-7000-8000-000000000001"}
			},
			wantErr:   true,
			wantErrIs: sources.ErrNotFound,
		},
		{
			name: "workspace reads source-specific data only",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _ := sourceFixture(t)
				id := researcherSource(t, dir, userID, "Book", nil, newUserField(t, dir, userID, "Clerk"))
				return &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if resp.Source.GetTitle() != "Book" {
					t.Fatalf("source %+v", resp.Source)
				}
				// The type's suggestions still arrive as empty metadata
				// rows — that join is per-source, unlike the vocabulary
				// lists, which each have their own RPC.
				if len(resp.Metadata) == 0 {
					t.Fatal("expected suggested metadata rows for the type")
				}
			},
		},
		{
			name: "a date outside any group asks the Source date",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _ := sourceFixture(t)
				id := researcherSource(t, dir, userID, "Tally", &engine.CitationFormats{Full: "{source.title}, {source.date:year}."})
				return &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if got := resp.GetDateRequirement(); got.GetNeed() != engine.CitationNeed_CITATION_NEED_NEEDED || got.GetMetElsewhere() {
					t.Errorf("date_requirement %+v, want needed, not met", got)
				}
			},
		},
		{
			name: "a date in a group is used",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _ := sourceFixture(t)
				id := researcherSource(t, dir, userID, "Notice", &engine.CitationFormats{Full: "{source.title}[ ({source.date:full})]."})
				return &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if got := resp.GetDateRequirement(); got.GetNeed() != engine.CitationNeed_CITATION_NEED_USED {
					t.Errorf("date_requirement %+v, want used", got)
				}
			},
		},
		{
			name: "a type with no formats asks nothing",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _ := sourceFixture(t)
				var ty engine.CreateSourceTypeResponse
				mustRPC(t, CreateSourceType, &engine.CreateSourceTypeRequest{ProjectDir: dir, UserId: userID, Label: "Plain ledger"}, &ty)
				var src engine.CreateSourceResponse
				mustRPC(t, CreateSource, &engine.CreateSourceRequest{
					ProjectDir: dir, UserId: userID, SourceTypeId: ty.GetType().GetId(), Title: "Plain",
				}, &src)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: src.GetSource().GetId()}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if resp.GetDateRequirement() != nil {
					t.Errorf("date %+v; want absent", resp.GetDateRequirement())
				}
			},
		},
		{
			name: "artifact boards",
			reqFn: func(t *testing.T) proto.Message {
				m := newMetadataOwners(t)
				mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
					ProjectDir: m.dir, UserId: m.userID, Owner: m.artifact, FieldId: m.suggested, ValueText: "FamilySearch",
				}, &engine.SetMetadataResponse{})
				artifactBoardOwner = m.page1
				return &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if len(resp.ArtifactMetadata) != len(resp.Artifacts) || len(resp.Artifacts) != 2 {
					t.Fatalf("%d boards for %d Artifacts", len(resp.ArtifactMetadata), len(resp.Artifacts))
				}
				for i, board := range resp.ArtifactMetadata {
					if board.GetOwnerId() != resp.Artifacts[i].GetId() {
						t.Fatalf("board %d is for %s, want the Artifact at that index, %s", i, board.GetOwnerId(), resp.Artifacts[i].GetId())
					}
					if len(withoutFormatRows(board.GetEntries())) != 1 || !board.GetEntries()[0].GetSuggested() {
						t.Fatalf("board %d = %+v, want the type's one suggestion only", i, board)
					}
					entry := board.GetEntries()[0]
					if holds := board.GetOwnerId() == artifactBoardOwner; entry.GetHasValue() != holds || (holds && entry.GetValueText() != "FamilySearch") {
						t.Fatalf("board %d entry %+v, holds value = %v", i, entry, holds)
					}
				}
			},
		},
		{
			name: "graph boards",
			reqFn: func(t *testing.T) proto.Message {
				m := newMetadataOwners(t)
				var ws engine.GetSourceWorkspaceResponse
				mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}, &ws)
				sourceType := ws.GetSource().GetSourceTypeId()
				second := newUserField(t, m.dir, m.userID, "Dwelling")
				mustRPC(t, AssignTypeField, &engine.AssignTypeFieldRequest{
					ProjectDir: m.dir, TypeId: sourceType, FieldId: second,
				}, &engine.AssignTypeFieldResponse{})
				m.createGraph(t, "Jones", m.page1)
				m.createGraph(t, "Smith", m.page2)
				mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
					ProjectDir: m.dir, UserId: m.userID, Owner: m.graph, FieldId: m.suggested, ValueText: "FamilySearch",
				}, &engine.SetMetadataResponse{})
				graphBoardOwner = m.defaultGraphID
				graphBoardSuggested = m.suggested
				return &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}
			},
			after: func(t *testing.T, raw []byte, req proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				var listed engine.ListEvidenceGraphsResponse
				mustRPC(t, ListEvidenceGraphs, &engine.ListEvidenceGraphsRequest{
					ProjectDir: req.(*engine.GetSourceWorkspaceRequest).GetProjectDir(),
					SourceId:   req.(*engine.GetSourceWorkspaceRequest).GetSourceId(),
				}, &listed)
				if len(resp.GraphMetadata) != 3 || len(listed.GetGraphs()) != 3 {
					t.Fatalf("%d boards for %d graphs", len(resp.GraphMetadata), len(listed.GetGraphs()))
				}
				for i, board := range resp.GraphMetadata {
					if board.GetOwnerId() != listed.GetGraphs()[i].GetId() {
						t.Fatalf("board %d is for %s, want the graph at that index, %s", i, board.GetOwnerId(), listed.GetGraphs()[i].GetId())
					}
					if len(withoutFormatRows(board.GetEntries())) != 2 {
						t.Fatalf("board %d = %+v, want both of the type's suggestions", i, board)
					}
					entry := metadataByField(board.GetEntries(), graphBoardSuggested)
					if holds := board.GetOwnerId() == graphBoardOwner; entry == nil || entry.GetHasValue() != holds || (holds && entry.GetValueText() != "FamilySearch") {
						t.Fatalf("board %d entry %+v, holds value = %v", i, entry, holds)
					}
				}
				if len(resp.ArtifactMetadata) != 2 || len(resp.Metadata) == 0 {
					t.Fatalf("artifact boards %d, source rows %d", len(resp.ArtifactMetadata), len(resp.Metadata))
				}
			},
		},
		{
			name: "artifact with non v7 id",
			reqFn: func(t *testing.T) proto.Message {
				m := newMetadataOwners(t)
				sid := uuid.MustParse(m.sourceID)
				damageCatalog(t, m.dir, `INSERT INTO artifacts (id, ref, source_id, label)
					VALUES (x'aaaaaaaaaaaa4aaa8aaaaaaaaaaaaaaa', 'ART-NONV7', ?, 'Legacy')`, sid[:])
				return &engine.GetSourceWorkspaceRequest{ProjectDir: m.dir, SourceId: m.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				const legacy = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
				if len(resp.ArtifactMetadata) != len(resp.Artifacts) || len(resp.Artifacts) != 3 {
					t.Fatalf("%d boards for %d Artifacts", len(resp.ArtifactMetadata), len(resp.Artifacts))
				}
				for i, a := range resp.Artifacts {
					if resp.ArtifactMetadata[i].GetOwnerId() != a.GetId() {
						t.Fatalf("board %d is for %s, want %s", i, resp.ArtifactMetadata[i].GetOwnerId(), a.GetId())
					}
				}
				found := false
				for _, a := range resp.Artifacts {
					found = found || a.GetId() == legacy
				}
				if !found {
					t.Fatalf("Artifacts %v lack %s", resp.Artifacts, legacy)
				}
			},
		},
		{
			name: "a stored type off the allowlist keeps the file and drops its path",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				damageCatalog(t, f.dir, `UPDATE files SET media_type = 'application/x-sh'
					WHERE id IN (SELECT file_id FROM artifacts)`)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if len(resp.Artifacts) != 1 {
					t.Fatalf("artifacts %+v", resp.Artifacts)
				}
				file := resp.Artifacts[0].GetFile()
				if file.GetRelPath() != "" {
					t.Fatalf("rel_path %q want empty", file.GetRelPath())
				}
				if file.GetOriginalFilename() != "page.png" || file.GetMediaType() != "application/x-sh" {
					t.Fatalf("file %+v", file)
				}
			},
		},
		{
			name: "cover thumbnail with a damaged type has no path",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				mustRPC(t, SetSourceCover, &engine.SetSourceCoverRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID,
					CoverMode: "artifact", PrimaryArtifactId: f.artifactID,
				}, &engine.SetSourceCoverResponse{})
				var before engine.GetSourceWorkspaceResponse
				mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}, &before)
				if before.Source.GetThumbnailRelPath() == "" {
					t.Fatalf("want a cover thumbnail before the damage, got %+v", before.Source)
				}
				damageCatalog(t, f.dir, `UPDATE files SET media_type = 'application/x-sh'
					WHERE id IN (SELECT derived_file_id FROM file_derivatives)`)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if resp.Source.GetThumbnailRelPath() != "" {
					t.Fatalf("thumbnail_rel_path %q want empty", resp.Source.GetThumbnailRelPath())
				}
			},
		},
		{
			name: "a checksum that does not parse keeps the file and drops its path",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				workspaceDamage = damagedThumbnail(t, f)
				damageCatalog(t, f.dir, `UPDATE files SET checksum_sha256 = 'not-a-checksum'
					WHERE id IN (SELECT file_id FROM artifacts)`)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if len(resp.Artifacts) != 1 {
					t.Fatalf("artifacts %+v", resp.Artifacts)
				}
				a := resp.Artifacts[0]
				file := a.GetFile()
				if file.GetRelPath() != "" {
					t.Fatalf("rel_path %q want empty", file.GetRelPath())
				}
				if file.GetOriginalFilename() != "page.png" || file.GetMediaType() != "image/png" || file.GetByteSize() == 0 {
					t.Fatalf("file %+v", file)
				}
				if a.GetThumbnailRelPath() == "" || a.GetThumbnailRelPath() != workspaceDamage {
					t.Fatalf("thumbnail_rel_path %q want %q", a.GetThumbnailRelPath(), workspaceDamage)
				}
			},
		},
		{
			name: "a missing File row keeps its id and drops the rest",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				workspaceDamage = damagedThumbnail(t, f)
				damageCatalog(t, f.dir, `DELETE FROM files WHERE id IN (SELECT file_id FROM artifacts)`)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if len(resp.Artifacts) != 1 {
					t.Fatalf("artifacts %+v", resp.Artifacts)
				}
				a := resp.Artifacts[0]
				file := a.GetFile()
				if file.GetId() == "" || file.GetId() != a.GetFileId() {
					t.Fatalf("file ref %+v want the artifact's file id %q", file, a.GetFileId())
				}
				if file.GetOriginalFilename() != "" || file.GetMediaType() != "" || file.GetRelPath() != "" {
					t.Fatalf("file %+v want id only", file)
				}
				if a.GetThumbnailRelPath() == "" || a.GetThumbnailRelPath() != workspaceDamage {
					t.Fatalf("thumbnail_rel_path %q want %q", a.GetThumbnailRelPath(), workspaceDamage)
				}
			},
		},
		{
			name: "cover thumbnail with a checksum that does not parse has no path",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				mustRPC(t, SetSourceCover, &engine.SetSourceCoverRequest{
					ProjectDir: f.dir, UserId: f.userID, SourceId: f.sourceID,
					CoverMode: "artifact", PrimaryArtifactId: f.artifactID,
				}, &engine.SetSourceCoverResponse{})
				var before engine.GetSourceWorkspaceResponse
				mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}, &before)
				if before.Source.GetThumbnailRelPath() == "" {
					t.Fatalf("want a cover thumbnail before the damage, got %+v", before.Source)
				}
				damageCatalog(t, f.dir, `UPDATE files SET checksum_sha256 = 'not-a-checksum'
					WHERE id IN (SELECT derived_file_id FROM file_derivatives)`)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if resp.Source.GetThumbnailRelPath() != "" {
					t.Fatalf("source thumbnail_rel_path %q want empty", resp.Source.GetThumbnailRelPath())
				}
				if len(resp.Artifacts) != 1 || resp.Artifacts[0].GetFile().GetRelPath() == "" {
					t.Fatalf("the artifact keeps its own file path: %+v", resp.Artifacts)
				}
			},
		},
		{
			name: "a raster type off the allowlist keeps the file and drops its path",
			reqFn: func(t *testing.T) proto.Message {
				f := sourceWithPNG(t)
				damageCatalog(t, f.dir, `DELETE FROM file_derivatives`)
				damageCatalog(t, f.dir, `UPDATE files SET media_type = 'image/jpg'
					WHERE id IN (SELECT file_id FROM artifacts)`)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: f.dir, SourceId: f.sourceID}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				var resp engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if len(resp.Artifacts) != 1 {
					t.Fatalf("artifacts %+v", resp.Artifacts)
				}
				file := resp.Artifacts[0].GetFile()
				if file.GetRelPath() != "" {
					t.Fatalf("rel_path %q want empty", file.GetRelPath())
				}
				if file.GetOriginalFilename() != "page.png" || file.GetMediaType() != "image/jpg" {
					t.Fatalf("file %+v", file)
				}
				if resp.Artifacts[0].GetThumbnailRelPath() != "" {
					t.Fatalf("thumbnail_rel_path %q want empty", resp.Artifacts[0].GetThumbnailRelPath())
				}
			},
		},
		{
			name: "url metadata carries the web link Go computes",
			reqFn: func(t *testing.T) proto.Message {
				req := urlMetadataSetFixture(t)
				req.ValueText = "www.example.org"
				mustRPC(t, SetMetadata, req, &engine.SetMetadataResponse{})
				return &engine.GetSourceWorkspaceRequest{ProjectDir: req.ProjectDir, SourceId: req.Owner.Id}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				entry := onlyValuedMetadata(t, raw)
				if entry.GetValueText() != "www.example.org" || entry.GetOpenHref() != "https://www.example.org" {
					t.Fatalf("entry %+v", entry)
				}
			},
		},
		{
			name: "text metadata has no web link",
			reqFn: func(t *testing.T) proto.Message {
				req := metadataSetFixture(t, "text")
				req.ValueText = "www.example.org"
				mustRPC(t, SetMetadata, req, &engine.SetMetadataResponse{})
				return &engine.GetSourceWorkspaceRequest{ProjectDir: req.ProjectDir, SourceId: req.Owner.Id}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				entry := onlyValuedMetadata(t, raw)
				if entry.GetValueText() != "www.example.org" || entry.GetOpenHref() != "" {
					t.Fatalf("entry %+v", entry)
				}
			},
		},
		{
			name: "a url value damaged to a file scheme has no web link",
			reqFn: func(t *testing.T) proto.Message {
				req := urlMetadataSetFixture(t)
				req.ValueText = "www.example.org"
				mustRPC(t, SetMetadata, req, &engine.SetMetadataResponse{})
				damageCatalog(t, req.ProjectDir, `UPDATE source_metadata SET value_text = 'file:///System/Applications/Calculator.app'`)
				return &engine.GetSourceWorkspaceRequest{ProjectDir: req.ProjectDir, SourceId: req.Owner.Id}
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				entry := onlyValuedMetadata(t, raw)
				if entry.GetValueText() != "file:///System/Applications/Calculator.app" || entry.GetOpenHref() != "" {
					t.Fatalf("entry %+v", entry)
				}
			},
		},
	})
}

// onlyValuedMetadata returns the one entry of a GetSourceWorkspace reply that
// holds a value (the rest are the type's unset suggestions).
func onlyValuedMetadata(t *testing.T, raw []byte) *engine.MetadataWorkspaceEntry {
	t.Helper()
	var resp engine.GetSourceWorkspaceResponse
	if err := proto.Unmarshal(raw, &resp); err != nil {
		t.Fatal(err)
	}
	var valued []*engine.MetadataWorkspaceEntry
	for _, e := range resp.Metadata {
		if e.GetHasValue() {
			valued = append(valued, e)
		}
	}
	if len(valued) != 1 {
		t.Fatalf("valued metadata %+v", valued)
	}
	return valued[0]
}

func TestSetMetadata(t *testing.T) {
	runRPC(t, SetMetadata, []rpcTest{
		{
			name: "set text metadata returns entry",
			reqFn: func(t *testing.T) proto.Message {
				req := metadataSetFixture(t, "text")
				req.ValueText = "Ada"
				return req
			},
			after: func(t *testing.T, raw []byte, req proto.Message) {
				sr := req.(*engine.SetMetadataRequest)
				entry := unmarshalSetMetadataEntry(t, raw)
				if entry.GetValueText() != "Ada" || !entry.GetHasValue() {
					t.Fatalf("entry %+v", entry)
				}
				if entry.GetField().GetId() != sr.FieldId {
					t.Fatalf("field %s want %s", entry.GetField().GetId(), sr.FieldId)
				}
			},
		},
		{
			name: "set url metadata accepts host-shaped values",
			reqFn: func(t *testing.T) proto.Message {
				req := metadataSetFixture(t, "text")
				req.FieldId = newField(t, req.ProjectDir, req.UserId, "Catalogue URL", "url")
				req.ValueText = "www.url.com"
				return req
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				entry := unmarshalSetMetadataEntry(t, raw)
				if entry.GetValueText() != "www.url.com" || entry.GetField().GetDataType() != "url" {
					t.Fatalf("entry %+v", entry)
				}
			},
		},
		{
			name: "set url metadata returns the web link",
			reqFn: func(t *testing.T) proto.Message {
				req := urlMetadataSetFixture(t)
				req.ValueText = "example.org/records"
				return req
			},
			after: func(t *testing.T, raw []byte, _ proto.Message) {
				entry := unmarshalSetMetadataEntry(t, raw)
				if entry.GetValueText() != "example.org/records" || entry.GetOpenHref() != "https://example.org/records" {
					t.Fatalf("entry %+v", entry)
				}
			},
		},
		{
			name: "set url metadata rejects file scheme",
			reqFn: func(t *testing.T) proto.Message {
				req := metadataSetFixture(t, "text")
				req.FieldId = newField(t, req.ProjectDir, req.UserId, "Bad URL", "url")
				req.ValueText = "file:/tmp"
				return req
			},
			wantErr:   true,
			wantErrIs: sourcemetadata.ErrInvalid,
		},
		{
			name: "set url metadata rejects a single label",
			reqFn: func(t *testing.T) proto.Message {
				req := metadataSetFixture(t, "text")
				req.FieldId = newField(t, req.ProjectDir, req.UserId, "Bare word URL", "url")
				req.ValueText = "jakerobins"
				return req
			},
			wantErr:   true,
			wantErrIs: sourcemetadata.ErrInvalid,
		},
	})
}

func TestDismissAndReorderMetadata(t *testing.T) {
	runRPC(t, DismissMetadataSuggestion, []rpcTest{
		{
			name: "dismiss suggestion returns metadata without that empty field",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _, sourceID, fieldID := metadataSuggestionFixture(t)
				return &engine.DismissMetadataSuggestionRequest{
					ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceID), FieldId: fieldID,
				}
			},
			after: func(t *testing.T, raw []byte, req proto.Message) {
				dismissReq := req.(*engine.DismissMetadataSuggestionRequest)
				var resp engine.DismissMetadataSuggestionResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				for _, e := range resp.Metadata {
					if e.GetField().GetId() == dismissReq.FieldId && !e.HasValue {
						t.Fatalf("dismissed empty suggestion %s still present", dismissReq.FieldId)
					}
				}
			},
		},
	})

	runRPC(t, ReorderMetadata, []rpcTest{
		{
			name: "reorder swaps visible metadata order",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _, sourceID, _ := metadataSuggestionFixture(t)
				wout, err := GetSourceWorkspace(marshalProto(t, &engine.GetSourceWorkspaceRequest{
					ProjectDir: dir, SourceId: sourceID,
				}))
				if err != nil {
					t.Fatal(err)
				}
				var ws engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(wout, &ws); err != nil {
					t.Fatal(err)
				}
				if len(ws.Metadata) < 2 {
					t.Fatalf("need ≥2 metadata rows, got %d", len(ws.Metadata))
				}
				ids := make([]string, len(ws.Metadata))
				for i, e := range ws.Metadata {
					ids[i] = e.Field.Id
				}
				// reverse
				for i, j := 0, len(ids)-1; i < j; i, j = i+1, j-1 {
					ids[i], ids[j] = ids[j], ids[i]
				}
				return &engine.ReorderMetadataRequest{
					ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceID), FieldIds: ids,
				}
			},
			after: func(t *testing.T, raw []byte, req proto.Message) {
				reorderReq := req.(*engine.ReorderMetadataRequest)
				var resp engine.ReorderMetadataResponse
				if err := proto.Unmarshal(raw, &resp); err != nil {
					t.Fatal(err)
				}
				if len(resp.Metadata) != len(reorderReq.FieldIds) {
					t.Fatalf("got %d metadata want %d", len(resp.Metadata), len(reorderReq.FieldIds))
				}
				for i, e := range resp.Metadata {
					if e.Field.Id != reorderReq.FieldIds[i] {
						t.Fatalf("index %d: got %s want %s", i, e.Field.Id, reorderReq.FieldIds[i])
					}
				}
			},
		},
	})
}

func TestDeleteSource(t *testing.T) {
	runRPC(t, DeleteSource, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "empty source erases",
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
				if _, err := AddSourceNote(marshalProto(t, &engine.AddSourceNoteRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Body: "faded",
				})); err != nil {
					t.Fatal(err)
				}
				return &engine.DeleteSourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id,
				}
			},
			want: &engine.DeleteSourceResponse{},
			after: func(t *testing.T, _ []byte, req proto.Message) {
				dr := req.(*engine.DeleteSourceRequest)
				_, err := GetSourceWorkspace(marshalProto(t, &engine.GetSourceWorkspaceRequest{
					ProjectDir: dr.ProjectDir, SourceId: dr.SourceId,
				}))
				if err == nil {
					t.Fatal("workspace still loads")
				}
			},
		},
		{
			name: "inbound artifact refuses",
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
				return &engine.DeleteSourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: created.Source.Id,
				}
			},
			wantErr:   true,
			wantErrIs: sources.ErrInUse,
		},
		{
			name: "missing refuses",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _ := sourceFixture(t)
				return &engine.DeleteSourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: "01890000-0000-7000-8000-000000000001",
				}
			},
			wantErr:   true,
			wantErrIs: sources.ErrNotFound,
		},
		{
			name: "malformed id refuses as an id, not a source",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _ := sourceFixture(t)
				return &engine.DeleteSourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: "00000000-0000-0000-0000-000000000001",
				}
			},
			wantErr:   true,
			wantErrIs: errInvalidID,
		},
	})
}

func metadataSuggestionFixture(t *testing.T) (dir, userID, typeID, sourceID, fieldID string) {
	t.Helper()
	dir, userID, typeID = sourceFixture(t)
	cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
		ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Meta src",
	}))
	if err != nil {
		t.Fatal(err)
	}
	var created engine.CreateSourceResponse
	if err := proto.Unmarshal(cout, &created); err != nil {
		t.Fatal(err)
	}
	sourceID = created.Source.Id
	sout, err := ListTypeSuggestions(marshalProto(t, &engine.ListTypeSuggestionsRequest{
		ProjectDir: dir, TypeId: typeID,
	}))
	if err != nil {
		t.Fatal(err)
	}
	var suggestions engine.ListTypeSuggestionsResponse
	if err := proto.Unmarshal(sout, &suggestions); err != nil {
		t.Fatal(err)
	}
	if len(suggestions.Suggestions) == 0 {
		t.Fatal("expected type suggestions")
	}
	// creator sits in an optional group of the formats, so it can be dismissed;
	// the type's needed fields (jurisdiction first) cannot.
	for _, sg := range suggestions.Suggestions {
		if sg.Field.Key == "creator" {
			fieldID = sg.Field.Id
		}
	}
	if fieldID == "" {
		t.Fatal("expected a creator suggestion")
	}
	return dir, userID, typeID, sourceID, fieldID
}

// copySourceFixture seeds Sources A and B, each with one fileless Artifact.
func copySourceFixture(t *testing.T) (dir, userID, typeID, sourceA, artifactA, artifactB string) {
	t.Helper()
	dir, userID, typeID = sourceFixture(t)
	seed := func(title string) (sourceID, artifactID string) {
		cout, err := CreateSource(marshalProto(t, &engine.CreateSourceRequest{
			ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: title,
		}))
		if err != nil {
			t.Fatal(err)
		}
		var created engine.CreateSourceResponse
		if err := proto.Unmarshal(cout, &created); err != nil {
			t.Fatal(err)
		}
		aout, err := CreateArtifact(marshalProto(t, &engine.CreateArtifactRequest{
			ProjectDir: dir, UserId: userID, SourceId: created.Source.Id, Label: "Scan",
		}))
		if err != nil {
			t.Fatal(err)
		}
		var art engine.CreateArtifactResponse
		if err := proto.Unmarshal(aout, &art); err != nil {
			t.Fatal(err)
		}
		return created.Source.Id, art.Artifact.Id
	}
	sourceA, artifactA = seed("Obituary A")
	_, artifactB = seed("Obituary B")
	return dir, userID, typeID, sourceA, artifactA, artifactB
}

func TestCopySource(t *testing.T) {
	runRPC(t, CopySource, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "rejects a malformed source id",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID, _, _, _ := copySourceFixture(t)
				return &engine.CopySourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: "nope", Title: "Copy", SourceTypeId: typeID,
				}
			},
			wantErr:   true,
			wantErrIs: errInvalidID,
		},
		{
			name: "copies a source with its Artifact",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID, sourceA, artifactA, _ := copySourceFixture(t)
				return &engine.CopySourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: sourceA, Title: "Copy of Obituary A",
					SourceTypeId: typeID, CopyCredibility: true,
					ArtifactIds: []string{artifactA},
				}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var resp engine.CopySourceResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				cr := req.(*engine.CopySourceRequest)
				if resp.Source.GetTitle() != "Copy of Obituary A" || resp.Source.GetSourceTypeId() != cr.SourceTypeId ||
					!strings.HasPrefix(resp.Source.GetRef(), "SRC-") || resp.Source.GetId() == cr.SourceId {
					t.Fatalf("source %+v", resp.Source)
				}
				if resp.Effects.GetRevision() <= 0 || !slices.Contains(resp.Effects.GetSourceScopes(), resp.Source.GetId()) {
					t.Fatalf("effects %+v", resp.Effects)
				}
				assertLatestAuditAction(t, cr.ProjectDir, "copy_source")
				wsOut, err := GetSourceWorkspace(marshalProto(t, &engine.GetSourceWorkspaceRequest{
					ProjectDir: cr.ProjectDir, SourceId: resp.Source.GetId(),
				}))
				if err != nil {
					t.Fatal(err)
				}
				var ws engine.GetSourceWorkspaceResponse
				if err := proto.Unmarshal(wsOut, &ws); err != nil {
					t.Fatal(err)
				}
				if len(ws.Artifacts) != 1 || ws.Artifacts[0].GetLabel() != "Scan" {
					t.Fatalf("artifacts %+v", ws.Artifacts)
				}
			},
		},
		{
			name: "copy carries the sent date, description and Private",
			reqFn: func(t *testing.T) proto.Message {
				req := notPublicDatedCopyRequest(t, pointDate(1880, 3, 12), true)
				req.Description = "District 13"
				req.DateMark = &engine.ValueMark{Supplied: true}
				return req
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var resp engine.CopySourceResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				d := resp.Source.GetDate()
				if d == nil || d.GetStartYear() != 1880 || d.GetStartMonth() != 3 || d.GetStartDay() != 12 ||
					resp.Source.DateSortKey == nil || resp.Source.GetIsPublic() ||
					!resp.Source.GetDateMark().GetSupplied() || resp.Source.GetDescription() != "District 13" {
					t.Fatalf("copy %+v", resp.Source)
				}
				assertLatestAuditAction(t, req.(*engine.CopySourceRequest).ProjectDir, "copy_source")
			},
		},
		{
			name: "copy with no date is undated and public",
			reqFn: func(t *testing.T) proto.Message {
				return notPublicDatedCopyRequest(t, nil, false)
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.CopySourceResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				if resp.Source.GetDate() != nil || resp.Source.DateSortKey != nil || !resp.Source.GetIsPublic() {
					t.Fatalf("copy %+v", resp.Source)
				}
			},
		},
		{
			name: "lays the draft over the original",
			reqFn: func(t *testing.T) proto.Message {
				req, pageID, _ := copyMetadataRequest(t)
				req.Metadata = &engine.MetadataDraft{Values: []*engine.MetadataValue{{FieldId: pageID, ValueText: "7"}}}
				return req
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var resp engine.CopySourceResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				cr := req.(*engine.CopySourceRequest)
				copied := boardEntries(t, cr.ProjectDir, sourceOwnerProto(resp.Source.GetId()))
				if e := metadataByKey(copied, "page"); e == nil || !e.GetHasValue() || e.GetValueText() != "7" {
					t.Errorf("the copy's page = %+v, want 7", e)
				}
				if e := metadataByKey(copied, "link"); e != nil && e.GetHasValue() {
					t.Errorf("the copy's link kept its value: %+v", e)
				}
				original := boardEntries(t, cr.ProjectDir, sourceOwnerProto(cr.SourceId))
				if e := metadataByKey(original, "page"); e == nil || e.GetValueText() != "3" {
					t.Errorf("the original's page = %+v, want 3", e)
				}
				if e := metadataByKey(original, "link"); e == nil || e.GetValueText() != "https://example.org/a" {
					t.Errorf("the original's link = %+v", e)
				}
			},
		},
		{
			name: "refuses a draft value",
			reqFn: func(t *testing.T) proto.Message {
				req, _, linkID := copyMetadataRequest(t)
				req.Metadata = &engine.MetadataDraft{Values: []*engine.MetadataValue{{FieldId: linkID, ValueText: "not a link"}}}
				return req
			},
			wantErr:   true,
			wantErrIs: sourcemetadata.ErrInvalid,
		},
		{
			name: "rejects a malformed artifact id",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID, sourceA, artifactA, _ := copySourceFixture(t)
				return &engine.CopySourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: sourceA, Title: "Copy", SourceTypeId: typeID,
					ArtifactIds: []string{artifactA, "nope"},
				}
			},
			wantErr:   true,
			wantErrIs: errInvalidID,
		},
		{
			name: "rejects another source's Artifact",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, typeID, sourceA, _, artifactB := copySourceFixture(t)
				return &engine.CopySourceRequest{
					ProjectDir: dir, UserId: userID, SourceId: sourceA, Title: "Copy", SourceTypeId: typeID,
					ArtifactIds: []string{artifactB},
				}
			},
			wantErr:   true,
			wantErrIs: sources.ErrInvalid,
		},
	})
}

// copyMetadataRequest is a copy of the fixture's first Source, whose own
// metadata holds a Page "3" and a Link "https://example.org/a" (both fields
// keyed by their lowercased label), with no draft. It returns the two field ids.
func copyMetadataRequest(t *testing.T) (req *engine.CopySourceRequest, pageID, linkID string) {
	t.Helper()
	dir, userID, typeID, sourceA, _, _ := copySourceFixture(t)
	pageID = newUserField(t, dir, userID, "Page")
	linkID = newField(t, dir, userID, "Link", "url")
	for id, text := range map[string]string{pageID: "3", linkID: "https://example.org/a"} {
		mustRPC(t, SetMetadata, &engine.SetMetadataRequest{
			ProjectDir: dir, UserId: userID, Owner: sourceOwnerProto(sourceA), FieldId: id, ValueText: text,
		}, &engine.SetMetadataResponse{})
	}
	return &engine.CopySourceRequest{
		ProjectDir: dir, UserId: userID, SourceId: sourceA, Title: "Copy", SourceTypeId: typeID,
	}, pageID, linkID
}

// notPublicDatedCopyRequest dates `12 Mar 1880` and hides the original, then
// asks to copy it with the credibility and the date and Private as
// given, and no description.
func notPublicDatedCopyRequest(t *testing.T, date *engine.DateValueInput, private bool) *engine.CopySourceRequest {
	t.Helper()
	dir, userID, typeID, sourceA, _, _ := copySourceFixture(t)
	mustRPC(t, SetSourceDate, &engine.SetSourceDateRequest{
		ProjectDir: dir, UserId: userID, SourceId: sourceA, Date: pointDate(1880, 3, 12),
	}, &engine.SetSourceDateResponse{})
	mustRPC(t, SetSourcePublic, &engine.SetSourcePublicRequest{
		ProjectDir: dir, UserId: userID, SourceId: sourceA, IsPublic: false,
	}, &engine.SetSourcePublicResponse{})
	return &engine.CopySourceRequest{
		ProjectDir: dir, UserId: userID, SourceId: sourceA, Title: "Copy", SourceTypeId: typeID,
		CopyCredibility: true, Date: date, IsPrivate: private,
	}
}

func pointDate(y, m, d int32) *engine.DateValueInput {
	return qualifiedDate("", y, m, d)
}

func qualifiedDate(qualifier string, y, m, d int32) *engine.DateValueInput {
	in := &engine.DateValueInput{Kind: datevalue.KindPoint, Qualifier: qualifier, StartYear: &y}
	if m != 0 {
		in.StartMonth = &m
	}
	if d != 0 {
		in.StartDay = &d
	}
	return in
}

func TestSetSourceDate(t *testing.T) {
	newSource := func(t *testing.T) (dir, userID, sourceID string) {
		dir, userID, typeID := sourceFixture(t)
		var created engine.CreateSourceResponse
		mustRPC(t, CreateSource, &engine.CreateSourceRequest{
			ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Register",
		}, &created)
		return dir, userID, created.Source.Id
	}
	set := func(t *testing.T, dir, userID, sourceID string, date *engine.DateValueInput, mark ...*engine.ValueMark) (*engine.SetSourceDateResponse, error) {
		t.Helper()
		var resp engine.SetSourceDateResponse
		req := &engine.SetSourceDateRequest{ProjectDir: dir, UserId: userID, SourceId: sourceID, Date: date}
		if len(mark) > 0 {
			req.Mark = mark[0]
		}
		err := rpc(t, SetSourceDate, req, &resp)
		return &resp, err
	}
	dateRows := func(t *testing.T, dir string) int {
		t.Helper()
		return countCatalogRows(t, dir, "date_values")
	}

	t.Run("set, edit in place, same, clear", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, id := newSource(t)

		resp, err := set(t, dir, userID, id, pointDate(1880, 0, 0))
		if err != nil {
			t.Fatal(err)
		}
		d := resp.Source.GetDate()
		if d.GetKind() != datevalue.KindPoint || d.GetStartYear() != 1880 || resp.Source.DateSortKey == nil ||
			resp.Effects.GetRevision() <= 0 || !slices.Contains(resp.Effects.GetSourceScopes(), id) {
			t.Fatalf("set %+v effects %+v", resp.Source, resp.Effects)
		}
		var ws engine.GetSourceWorkspaceResponse
		mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}, &ws)
		if ws.Source.GetDate().GetStartYear() != 1880 || ws.Source.DateSortKey == nil {
			t.Fatalf("workspace source %+v", ws.Source)
		}
		if n := dateRows(t, dir); n != 1 {
			t.Fatalf("date rows %d", n)
		}

		if resp, err = set(t, dir, userID, id, qualifiedDate(datevalue.QualifierABT, 1880, 3, 12)); err != nil {
			t.Fatal(err)
		}
		d = resp.Source.GetDate()
		if d.GetQualifier() != datevalue.QualifierABT || d.GetStartMonth() != 3 || d.GetStartDay() != 12 || dateRows(t, dir) != 1 {
			t.Fatalf("edit %+v rows=%d", resp.Source, dateRows(t, dir))
		}

		if resp, err = set(t, dir, userID, id, qualifiedDate(datevalue.QualifierABT, 1880, 3, 12)); err != nil {
			t.Fatal(err)
		}
		if resp.Effects.GetRevision() != 0 || len(resp.Effects.GetSourceScopes()) != 0 {
			t.Fatalf("same date wrote: %+v", resp.Effects)
		}

		// A date with a blank kind clears, whatever else it holds.
		if resp, err = set(t, dir, userID, id, &engine.DateValueInput{Kind: " ", Phrase: "ignored"}); err != nil {
			t.Fatal(err)
		}
		if resp.Source.GetDate() != nil || resp.Source.DateSortKey != nil || dateRows(t, dir) != 0 {
			t.Fatalf("clear %+v rows=%d", resp.Source, dateRows(t, dir))
		}
		if resp.Effects.GetRevision() <= 0 {
			t.Fatalf("clear effects %+v", resp.Effects)
		}
	})
	t.Run("invalid date keeps the stored one", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, id := newSource(t)
		if _, err := set(t, dir, userID, id, pointDate(1880, 0, 0)); err != nil {
			t.Fatal(err)
		}
		month := int32(13)
		_, err := set(t, dir, userID, id, &engine.DateValueInput{Kind: datevalue.KindPoint, StartMonth: &month})
		if !errors.Is(err, datevalue.ErrInvalid) {
			t.Fatalf("err %v", err)
		}
		var ws engine.GetSourceWorkspaceResponse
		mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}, &ws)
		if ws.Source.GetDate().GetStartYear() != 1880 {
			t.Fatalf("stored date %+v", ws.Source.GetDate())
		}
	})
	t.Run("phrase-only date has no sort key", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, id := newSource(t)
		resp, err := set(t, dir, userID, id, &engine.DateValueInput{Kind: datevalue.KindPoint, Phrase: "in the reign of Victoria"})
		if err != nil {
			t.Fatal(err)
		}
		if resp.Source.GetDate().GetPhrase() == "" || resp.Source.DateSortKey != nil {
			t.Fatalf("source %+v", resp.Source)
		}
	})
	t.Run("marks", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, id := newSource(t)
		unknown := &engine.ValueMark{Unknown: true}
		supplied := &engine.ValueMark{Supplied: true}
		read := func(t *testing.T) (ws, list *engine.Source) {
			t.Helper()
			var w engine.GetSourceWorkspaceResponse
			mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}, &w)
			var l engine.ListSourcesResponse
			mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: dir}, &l)
			if len(l.Sources) != 1 {
				t.Fatalf("list %+v", l.Sources)
			}
			return w.Source, l.Sources[0]
		}

		resp, err := set(t, dir, userID, id, nil, unknown)
		if err != nil {
			t.Fatal(err)
		}
		if !resp.Source.GetDateMark().GetUnknown() || resp.Source.GetDate() != nil || resp.Source.DateSortKey != nil || resp.Effects.GetRevision() <= 0 {
			t.Fatalf("unknown %+v effects %+v", resp.Source, resp.Effects)
		}
		if ws, list := read(t); !ws.GetDateMark().GetUnknown() || !list.GetDateMark().GetUnknown() {
			t.Fatalf("read unknown: %+v / %+v", ws.GetDateMark(), list.GetDateMark())
		}
		if resp, err = set(t, dir, userID, id, nil, unknown); err != nil || resp.Effects.GetRevision() != 0 {
			t.Fatalf("repeat err=%v effects %+v", err, resp.Effects)
		}
		// A blank kind is no date.
		if resp, err = set(t, dir, userID, id, &engine.DateValueInput{Kind: " "}, unknown); err != nil || !resp.Source.GetDateMark().GetUnknown() {
			t.Fatalf("blank kind err=%v source %+v", err, resp.Source)
		}

		if resp, err = set(t, dir, userID, id, pointDate(1880, 0, 0), supplied); err != nil {
			t.Fatal(err)
		}
		if !resp.Source.GetDateMark().GetSupplied() || resp.Source.GetDateMark().GetUnknown() || resp.Source.DateSortKey == nil {
			t.Fatalf("supplied %+v", resp.Source)
		}
		if ws, list := read(t); !ws.GetDateMark().GetSupplied() || !list.GetDateMark().GetSupplied() {
			t.Fatalf("read supplied: %+v / %+v", ws.GetDateMark(), list.GetDateMark())
		}
		if resp, err = set(t, dir, userID, id, pointDate(1880, 0, 0), supplied); err != nil || resp.Effects.GetRevision() != 0 {
			t.Fatalf("repeat err=%v effects %+v", err, resp.Effects)
		}

		// A date with unknown settles to a plain date.
		if resp, err = set(t, dir, userID, id, pointDate(1890, 0, 0), unknown); err != nil {
			t.Fatalf("date with unknown: %v", err)
		}
		if resp.Source.GetDate().GetStartYear() != 1890 || resp.Source.GetDateMark() != nil {
			t.Fatalf("date with unknown settled to %+v", resp.Source)
		}
		if resp, err = set(t, dir, userID, id, pointDate(1880, 0, 0), supplied); err != nil || !resp.Source.GetDateMark().GetSupplied() {
			t.Fatalf("supplied again: %v, %+v", err, resp.Source)
		}

		// No mark over a supplied date clears the mark and keeps the date.
		if resp, err = set(t, dir, userID, id, pointDate(1880, 0, 0)); err != nil {
			t.Fatal(err)
		}
		if resp.Source.GetDateMark() != nil || resp.Source.GetDate().GetStartYear() != 1880 {
			t.Fatalf("no mark %+v", resp.Source)
		}
	})
	t.Run("a marked date comes back as a citation prints it", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, id := newSource(t)
		cases := []struct {
			name string
			date *engine.DateValueInput
			mark *engine.ValueMark
			want string
		}{
			{"supplied", pointDate(1880, 3, 12), &engine.ValueMark{Supplied: true}, "[12 March 1880]"},
			{"unknown", nil, &engine.ValueMark{Unknown: true}, "n.d."},
			{"plain date", pointDate(1880, 3, 12), nil, ""},
			{"supplied with no date", nil, &engine.ValueMark{Supplied: true}, ""},
		}
		for _, c := range cases {
			resp, err := set(t, dir, userID, id, c.date, c.mark)
			if err != nil {
				t.Fatalf("%s: %v", c.name, err)
			}
			if got := resp.Source.GetDateDisplayText(); got != c.want {
				t.Fatalf("%s: DateDisplayText = %q, want %q", c.name, got, c.want)
			}
		}
	})
	t.Run("unknown source", func(t *testing.T) {
		t.Cleanup(func() { _ = catalogsession.CloseAll() })
		dir, userID, _ := newSource(t)
		_, err := set(t, dir, userID, "00000000-0000-7000-8000-000000000000", pointDate(1880, 0, 0))
		if !errors.Is(err, sources.ErrNotFound) {
			t.Fatalf("err %v", err)
		}
	})
	runRPC(t, SetSourceDate, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
	})
}

func TestSetSourcePublic(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	dir, userID, typeID := sourceFixture(t)
	var created engine.CreateSourceResponse
	mustRPC(t, CreateSource, &engine.CreateSourceRequest{
		ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Register",
	}, &created)
	id := created.Source.Id
	if !created.Source.GetIsPublic() {
		t.Fatalf("created source is not public: %+v", created.Source)
	}

	var resp engine.SetSourcePublicResponse
	mustRPC(t, SetSourcePublic, &engine.SetSourcePublicRequest{ProjectDir: dir, UserId: userID, SourceId: id, IsPublic: false}, &resp)
	if resp.Source.GetIsPublic() || resp.Effects.GetRevision() <= 0 || !slices.Contains(resp.Effects.GetSourceScopes(), id) {
		t.Fatalf("set false %+v effects %+v", resp.Source, resp.Effects)
	}
	var ws engine.GetSourceWorkspaceResponse
	mustRPC(t, GetSourceWorkspace, &engine.GetSourceWorkspaceRequest{ProjectDir: dir, SourceId: id}, &ws)
	if ws.Source.GetIsPublic() {
		t.Fatalf("workspace source %+v", ws.Source)
	}
	var list engine.ListSourcesResponse
	mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: dir}, &list)
	if len(list.Sources) != 1 || list.Sources[0].GetIsPublic() {
		t.Fatalf("list %+v", list.Sources)
	}

	var again engine.SetSourcePublicResponse
	mustRPC(t, SetSourcePublic, &engine.SetSourcePublicRequest{ProjectDir: dir, UserId: userID, SourceId: id, IsPublic: false}, &again)
	if again.Effects.GetRevision() != 0 {
		t.Fatalf("unchanged flag wrote: %+v", again.Effects)
	}
	mustRPC(t, SetSourcePublic, &engine.SetSourcePublicRequest{ProjectDir: dir, UserId: userID, SourceId: id, IsPublic: true}, &resp)
	if !resp.Source.GetIsPublic() {
		t.Fatalf("set true %+v", resp.Source)
	}
	t.Run("unknown source", func(t *testing.T) {
		_, err := SetSourcePublic(marshalProto(t, &engine.SetSourcePublicRequest{
			ProjectDir: dir, UserId: userID, SourceId: "00000000-0000-7000-8000-000000000000", IsPublic: false,
		}))
		if !errors.Is(err, sources.ErrNotFound) {
			t.Fatalf("err %v", err)
		}
	})
	runRPC(t, SetSourcePublic, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
	})
}

// countCatalogRows is how many rows table holds.
func countCatalogRows(t *testing.T, dir, table string) int {
	t.Helper()
	var n int
	err := catalogsession.Do(dir, func(c *database.Catalog) error {
		n = dbtest.Count(t, dbtest.MustDB(t, c), `SELECT COUNT(*) FROM `+table)
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	return n
}

// TestSourceCreatedAt: created_at is the create transaction's time on every
// Source the handlers return, and an update does not move it.
func TestSourceCreatedAt(t *testing.T) {
	dir, userID, typeID := sourceFixture(t)
	var created engine.CreateSourceResponse
	mustRPC(t, CreateSource, &engine.CreateSourceRequest{
		ProjectDir: dir, UserId: userID, SourceTypeId: typeID, Title: "Passport",
	}, &created)
	at := created.Source.GetCreatedAt()
	if at == "" {
		t.Fatalf("CreateSource: no created_at: %+v", created.Source)
	}
	var updated engine.UpdateSourceResponse
	mustRPC(t, UpdateSource, &engine.UpdateSourceRequest{
		ProjectDir: dir, UserId: userID, SourceId: created.Source.GetId(), SourceTypeId: typeID, Title: "Passport 1948",
	}, &updated)
	if updated.Source.GetCreatedAt() != at {
		t.Fatalf("UpdateSource: created_at %q want %q", updated.Source.GetCreatedAt(), at)
	}
	var listed engine.ListSourcesResponse
	mustRPC(t, ListSources, &engine.ListSourcesRequest{ProjectDir: dir}, &listed)
	if len(listed.GetSources()) != 1 || listed.GetSources()[0].GetCreatedAt() != at {
		t.Fatalf("ListSources: %+v want created_at %q", listed.GetSources(), at)
	}
	var copied engine.CopySourceResponse
	mustRPC(t, CopySource, &engine.CopySourceRequest{
		ProjectDir: dir, UserId: userID, SourceId: created.Source.GetId(), Title: "Copy", SourceTypeId: typeID,
	}, &copied)
	if copied.Source.GetCreatedAt() == "" {
		t.Fatalf("CopySource: no created_at: %+v", copied.Source)
	}
}
