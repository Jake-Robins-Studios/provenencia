package artifacts_test

import (
	"bytes"
	"database/sql"
	"errors"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations/citationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/filederivatives"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/derivatives"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// createChanges creates an Artifact and returns the changes of that write.
func createChanges(t *testing.T, c *database.Catalog, in artifacts.CreateInput) (artifacts.Artifact, []rowchange.Change, error) {
	t.Helper()
	var changes []rowchange.Change
	a, err := writes.Call(c, writes.Op{Action: "create_artifact", UserID: []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}},
		func(tx *database.Tx) (artifacts.Artifact, []rowchange.Change, error) {
			a, ch, err := artifacts.Create(tx, []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}, in)
			changes = ch
			return a, ch, err
		})
	return a, changes, err
}

func TestArtifacts(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}

	mustUser := func(t *testing.T, c *database.Catalog) {
		t.Helper()
		r, err := ref.Mint(ref.PrefixUser)
		if err != nil {
			t.Fatal(err)
		}
		if err := users.Upsert(c, userID, "Jake", r); err != nil {
			t.Fatal(err)
		}
	}
	mustSource := func(t *testing.T, c *database.Catalog) sources.Source {
		t.Helper()
		typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
			Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
		})
		if err != nil {
			t.Fatal(err)
		}
		s, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
			return sources.Create(tx, userID, sources.CreateInput{
				SourceTypeID: typeID,
				Title:        "Family Bible",
			})
		})
		if err != nil {
			t.Fatal(err)
		}
		return s
	}
	mustFile := func(t *testing.T, c *database.Catalog, name string, data []byte) files.File {
		t.Helper()
		path := filepath.Join(t.TempDir(), name)
		if err := os.WriteFile(path, data, 0o644); err != nil {
			t.Fatal(err)
		}
		res, err := ingest.File(c, path, userID)
		if err != nil {
			t.Fatal(err)
		}
		return res.File
	}
	latestAction := func(t *testing.T, c *database.Catalog) string {
		t.Helper()
		db := dbtest.MustDB(t, c)
		var actionType string
		if err := db.QueryRow(`SELECT action_type FROM audit_transactions ORDER BY revision DESC LIMIT 1`).Scan(&actionType); err != nil {
			t.Fatal(err)
		}
		return actionType
	}
	latestDiffs := func(t *testing.T, c *database.Catalog) map[string]rowchange.FieldDiff {
		t.Helper()
		db := dbtest.MustDB(t, c)
		_, revision := dbtest.LatestRevision(t, db)
		return revision[len(revision)-1].Fields
	}
	artifactCount := func(t *testing.T, c *database.Catalog) int {
		t.Helper()
		db := dbtest.MustDB(t, c)
		var n int
		if err := db.QueryRow(`SELECT COUNT(*) FROM artifacts`).Scan(&n); err != nil {
			t.Fatal(err)
		}
		return n
	}

	tests := []struct {
		name string
		run  func(t *testing.T, c *database.Catalog)
	}{
		{
			name: "create links to the Default graph when Graphs is the zero value or names it",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				graph := evidencegraphstest.SoleGraph(t, c, src.ID).ID
				for name, links := range map[string]evidencegraphs.GraphLinks{
					"zero":  {},
					"named": {Given: true, IDs: [][]byte{graph}},
				} {
					a, changes, err := createChanges(t, c, artifacts.CreateInput{SourceID: src.ID, Label: "Scan " + name, Graphs: links})
					if err != nil {
						t.Fatalf("%s: %v", name, err)
					}
					if got := dbtest.ChangeKinds(changes); len(got) != 2 || got[0] != "artifact create" || got[1] != "evidence_graph_artifact create" {
						t.Fatalf("%s: changes %v", name, got)
					}
					if links := evidencegraphstest.ArtifactGraphs(t, c, a.ID); len(links) != 1 || !bytes.Equal(links[0], graph) {
						t.Fatalf("%s: links %x", name, links)
					}
				}
			},
		},
		{
			name: "create refuses graphs it cannot link and writes nothing",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				typeID, err := sourcetypes.Lookup(c, "book", vocabkey.OriginProvenencia)
				if err != nil {
					t.Fatal(err)
				}
				other, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
					return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID.ID, Title: "Other"})
				})
				if err != nil {
					t.Fatal(err)
				}
				graph := evidencegraphstest.SoleGraph(t, c, src.ID).ID
				unknown := make([]byte, 16)
				unknown[0] = 9
				bad := map[string][][]byte{
					"another Source": {evidencegraphstest.SoleGraph(t, c, other.ID).ID},
					"unknown":        {unknown},
					"malformed":      {graph[:15]},
					"repeated":       {graph, graph},
				}
				before := artifactCount(t, c)
				for name, ids := range bad {
					_, _, err := createChanges(t, c, artifacts.CreateInput{SourceID: src.ID, Label: "Scan", Graphs: evidencegraphs.GraphLinks{Given: true, IDs: ids}})
					if !errors.Is(err, evidencegraphs.ErrInvalid) {
						t.Fatalf("%s: got %v", name, err)
					}
					if artifactCount(t, c) != before {
						t.Fatalf("%s: artifact survived the refusal", name)
					}
				}
			},
		},
		{
			name: "create fileless and get by ref",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				a, err := runCreate(c, userID, artifacts.CreateInput{
					SourceID:    src.ID,
					Label:       "Physical copy",
					Description: "held by Mary",
				})
				if err != nil {
					t.Fatal(err)
				}
				if !ref.Valid(a.Ref) || a.Ref[:4] != "ART-" {
					t.Fatalf("ref %q", a.Ref)
				}
				if a.FileID != nil {
					t.Fatalf("expected nil file_id %+v", a)
				}
				if a.Label != "Physical copy" {
					t.Fatalf("label %q", a.Label)
				}
				if latestAction(t, c) != "create_artifact" {
					t.Fatalf("action %q", latestAction(t, c))
				}
				got, err := artifacts.Get(c, a.ID)
				if err != nil {
					t.Fatal(err)
				}
				if got.Label != "Physical copy" || got.Description != "held by Mary" || got.FileID != nil {
					t.Fatalf("got %+v", got)
				}
				byRef, err := artifacts.GetByRef(c, a.Ref)
				if err != nil || string(byRef.ID) != string(a.ID) {
					t.Fatalf("%v %+v", err, byRef)
				}
			},
		},
		{
			name: "create with file_id",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				f := mustFile(t, c, "scan.jpg", []byte("jpeg-bytes"))
				a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: f.ID, Label: "Scan"})
				if err != nil {
					t.Fatal(err)
				}
				if string(a.FileID) != string(f.ID) {
					t.Fatalf("file_id %+v", a)
				}
				got, err := artifacts.Get(c, a.ID)
				if err != nil || string(got.FileID) != string(f.ID) {
					t.Fatalf("%v %+v", err, got)
				}
			},
		},
		{
			name: "reject empty label",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				if _, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "  "}); !errors.Is(err, artifacts.ErrInvalid) {
					t.Fatalf("got %v", err)
				}
				a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Keep"})
				if err != nil {
					t.Fatal(err)
				}
				a.Label = ""
				if err := runUpdate(c, userID, a); !errors.Is(err, artifacts.ErrInvalid) {
					t.Fatalf("update empty label %v", err)
				}
			},
		},
		{
			name: "attach first file then reject replace",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Photo", Description: "photo"})
				if err != nil {
					t.Fatal(err)
				}
				f1 := mustFile(t, c, "a.bin", []byte("file-one"))
				if err := runAttach(c, userID, a.ID, f1.ID); err != nil {
					t.Fatal(err)
				}
				if latestAction(t, c) != "update_artifact" {
					t.Fatalf("action %q", latestAction(t, c))
				}
				diffs := latestDiffs(t, c)
				if diffs["file_id"].Old != nil || diffs["file_id"].New == nil {
					t.Fatalf("attach diff %+v", diffs["file_id"])
				}

				f2 := mustFile(t, c, "b.bin", []byte("file-two"))
				if err := runAttach(c, userID, a.ID, f2.ID); !errors.Is(err, artifacts.ErrFileAlreadyAttached) {
					t.Fatalf("got %v", err)
				}
				got, err := artifacts.Get(c, a.ID)
				if err != nil || string(got.FileID) != string(f1.ID) {
					t.Fatalf("%v %+v", err, got)
				}
				if _, err := files.Lookup(c, f1.ID); err != nil {
					t.Fatalf("old file retained: %v", err)
				}
				if _, err := files.Lookup(c, f2.ID); err != nil {
					t.Fatalf("new file: %v", err)
				}
			},
		},
		{
			name: "reject clearing file_id",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				f := mustFile(t, c, "x.bin", []byte("x"))
				a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: f.ID, Label: "X"})
				if err != nil {
					t.Fatal(err)
				}
				a.FileID = nil
				if err := runUpdate(c, userID, a); !errors.Is(err, artifacts.ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
		{
			name: "reject unknown source file and user",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				missing := make([]byte, 16)
				missing[15] = 9
				if _, err := runCreate(c, userID, artifacts.CreateInput{SourceID: missing, Label: "X"}); !errors.Is(err, artifacts.ErrInvalid) {
					t.Fatalf("bad source %v", err)
				}
				if _, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: missing, Label: "X"}); !errors.Is(err, artifacts.ErrInvalid) {
					t.Fatalf("bad file %v", err)
				}
				if _, err := runCreate(c, nil, artifacts.CreateInput{SourceID: src.ID, Label: "X"}); !errors.Is(err, artifacts.ErrInvalid) {
					t.Fatalf("nil user %v", err)
				}
				if _, err := runCreate(c, []byte{1}, artifacts.CreateInput{SourceID: src.ID, Label: "X"}); !errors.Is(err, artifacts.ErrInvalid) {
					t.Fatalf("short user %v", err)
				}
			},
		},
		{
			name: "list by source only",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
					Key: "photo", Origin: vocabkey.OriginProvenencia, Label: "Photo",
				})
				if err != nil {
					t.Fatal(err)
				}
				s1, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
					return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "One"})
				})
				if err != nil {
					t.Fatal(err)
				}
				s2, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
					return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Two"})
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, err := runCreate(c, userID, artifacts.CreateInput{SourceID: s1.ID, Label: "a", Description: "a"}); err != nil {
					t.Fatal(err)
				}
				if _, err := runCreate(c, userID, artifacts.CreateInput{SourceID: s1.ID, Label: "b", Description: "b"}); err != nil {
					t.Fatal(err)
				}
				if _, err := runCreate(c, userID, artifacts.CreateInput{SourceID: s2.ID, Label: "c", Description: "c"}); err != nil {
					t.Fatal(err)
				}
				list, err := artifacts.ListBySource(c, s1.ID)
				if err != nil || len(list) != 2 {
					t.Fatalf("%v len=%d", err, len(list))
				}
				for _, a := range list {
					if string(a.SourceID) != string(s1.ID) {
						t.Fatalf("wrong source %+v", a)
					}
				}
			},
		},
		{
			name: "source delete refused while artifact exists",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				f := mustFile(t, c, "keep.bin", []byte("keep"))
				if _, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: f.ID, Label: "Keep"}); err != nil {
					t.Fatal(err)
				}
				if artifactCount(t, c) != 1 {
					t.Fatalf("count %d", artifactCount(t, c))
				}
				db := dbtest.MustDB(t, c)
				if _, err := db.Exec(`DELETE FROM sources WHERE id = ?`, src.ID); err == nil {
					t.Fatal("expected source delete to fail while an artifact remains")
				}
				if artifactCount(t, c) != 1 {
					t.Fatalf("artifact count %d", artifactCount(t, c))
				}
				if _, err := files.Lookup(c, f.ID); err != nil {
					t.Fatalf("file retained: %v", err)
				}
			},
		},
		{
			name: "artifact without citation deletes file remains",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				f := mustFile(t, c, "scan.bin", []byte("scan"))
				a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: f.ID, Label: "Scan"})
				if err != nil {
					t.Fatal(err)
				}
				db := dbtest.MustDB(t, c)
				if _, err := db.Exec(`DELETE FROM artifacts WHERE id = ?`, a.ID); err != nil {
					t.Fatal(err)
				}
				if artifactCount(t, c) != 0 {
					t.Fatalf("count %d", artifactCount(t, c))
				}
				if _, err := files.Lookup(c, f.ID); err != nil {
					t.Fatalf("file retained: %v", err)
				}
			},
		},
		{
			name: "update label and description",
			run: func(t *testing.T, c *database.Catalog) {
				mustUser(t, c)
				src := mustSource(t, c)
				a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Old label", Description: "old"})
				if err != nil {
					t.Fatal(err)
				}
				a.Label = "New label"
				a.Description = "new"
				if err := runUpdate(c, userID, a); err != nil {
					t.Fatal(err)
				}
				got, err := artifacts.Get(c, a.ID)
				if err != nil || got.Label != "New label" || got.Description != "new" {
					t.Fatalf("%v %+v", err, got)
				}
			},
		},
		{
			name: "get missing returns ErrNoRows",
			run: func(t *testing.T, c *database.Catalog) {
				_, err := artifacts.Get(c, make([]byte, 16))
				if !errors.Is(err, sql.ErrNoRows) {
					t.Fatalf("got %v", err)
				}
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c, err := database.Create(t.TempDir(), "t.provenencia")
			if err != nil {
				t.Fatal(err)
			}
			defer c.Close()
			tt.run(t, c)
		})
	}
}

func TestArtifactDelete(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
	})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Family Bible"})
	})
	if err != nil {
		t.Fatal(err)
	}

	fileless, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Physical"})
	if err != nil {
		t.Fatal(err)
	}
	if err := runDelete(c, userID, fileless.ID); err != nil {
		t.Fatal(err)
	}
	if _, err := artifacts.Get(c, fileless.ID); !errors.Is(err, sql.ErrNoRows) {
		t.Fatalf("artifact left %v", err)
	}
	db := dbtest.MustDB(t, c)
	var action string
	if err := db.QueryRow(`SELECT action_type FROM audit_transactions ORDER BY revision DESC LIMIT 1`).Scan(&action); err != nil {
		t.Fatal(err)
	}
	if action != "delete_artifact" {
		t.Fatalf("audit %q", action)
	}

	cited, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Cited scan"})
	if err != nil {
		t.Fatal(err)
	}
	citedGraph := evidencegraphstest.SoleGraph(t, c, src.ID).ID
	if _, err := citationstest.Create(c, userID, citations.CreateInput{
		GraphID:    citedGraph,
		ArtifactID: cited.ID, LocatorJSON: depictionvaluetest.Locator,
	}); err != nil {
		t.Fatal(err)
	}
	if err := runDelete(c, userID, cited.ID); !errors.Is(err, artifacts.ErrInUse) {
		t.Fatalf("citation inbound %v", err)
	}

	fileID, err := files.NewID()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	if err := files.Insert(tx, files.File{
		ID: fileID, ChecksumSHA256: "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee",
		OriginalFilename: "share.jpg", MediaType: "image/jpeg", ByteSize: 4,
	}); err != nil {
		t.Fatal(err)
	}
	if err := tx.Commit(); err != nil {
		t.Fatal(err)
	}
	share1, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: fileID, Label: "Share 1"})
	if err != nil {
		t.Fatal(err)
	}
	share2, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: fileID, Label: "Share 2"})
	if err != nil {
		t.Fatal(err)
	}
	if err := runDelete(c, userID, share1.ID); err != nil {
		t.Fatal(err)
	}
	if _, err := files.Lookup(c, fileID); err != nil {
		t.Fatalf("shared file gone %v", err)
	}
	if err := runDelete(c, userID, share2.ID); err != nil {
		t.Fatal(err)
	}
	if _, err := files.Lookup(c, fileID); !errors.Is(err, sql.ErrNoRows) {
		t.Fatalf("last pointer left files %v", err)
	}

	t.Run("releases its metadata", func(t *testing.T) {
		art, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Census page"})
		if err != nil {
			t.Fatal(err)
		}
		provider, _, err := writes.Run(c, writes.Op{Action: "create_metadata_field", UserID: userID}, func(tx *database.Tx) (metadatafields.Field, []rowchange.Change, error) {
			return metadatafields.Create(tx, "Provider", metadatafields.DataTypeText, "", "")
		})
		if err != nil {
			t.Fatal(err)
		}
		dismissed, _, err := writes.Run(c, writes.Op{Action: "create_metadata_field", UserID: userID}, func(tx *database.Tx) (metadatafields.Field, []rowchange.Change, error) {
			return metadatafields.Create(tx, "Film", metadatafields.DataTypeText, "", "")
		})
		if err != nil {
			t.Fatal(err)
		}
		owner := sourcemetadata.Owner{Level: vocabkey.LevelArtifact, ID: art.ID}
		if _, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			_, ch, err := sourcemetadata.Set(tx, userID, owner, sourcemetadata.Input{FieldID: provider.ID, ValueText: "FamilySearch"})
			if err != nil {
				return nil, err
			}
			more, err := sourcemetadata.DismissSuggestion(tx, userID, owner, dismissed.ID)
			return append(ch, more...), err
		}); err != nil {
			t.Fatal(err)
		}
		if err := runDelete(c, userID, art.ID); err != nil {
			t.Fatal(err)
		}
		_, revision := dbtest.LatestRevision(t, db)
		got := dbtest.ChangeKinds(revision)
		// Set also lays the value's field in the layout, so two layout rows.
		want := []string{"evidence_graph_artifact delete", "artifact_metadata delete", "artifact_metadata_layout delete", "artifact_metadata_layout delete", "artifact delete"}
		if !slices.Equal(got, want) {
			t.Fatalf("changes %v, want %v", got, want)
		}
		for _, ch := range revision[1:4] {
			if ch.Fields["artifact_id"].Old != database.UUIDString(art.ID) {
				t.Fatalf("%s lacks artifact_id: %+v", ch.EntityType, ch.Fields)
			}
		}
		for _, table := range []string{"artifact_metadata", "artifact_metadata_layout"} {
			if n := dbtest.Count(t, db, `SELECT COUNT(*) FROM `+table); n != 0 {
				t.Fatalf("%s left %d rows", table, n)
			}
		}
		// The released values resolve to the Source's scope and report the
		// field list's usage, though the Artifact row is gone.
		tx, err := db.Begin()
		if err != nil {
			t.Fatal(err)
		}
		defer func() { _ = tx.Rollback() }()
		set, err := effects.Resolve(tx, revision)
		if err != nil {
			t.Fatal(err)
		}
		if len(set.SourceScopes) != 1 || !bytes.Equal(set.SourceScopes[0], src.ID) {
			t.Fatalf("SourceScopes = %x, want the Source %x", set.SourceScopes, src.ID)
		}
		if !set.Has(effects.ListMetadataFieldUsage) {
			t.Fatalf("Lists = %v, want metadata_field_usage", set.Lists)
		}
	})

	t.Run("cover erase", func(t *testing.T) {
		newCoverArtifact := func() artifacts.Artifact {
			t.Helper()
			pngPath := filepath.Join(t.TempDir(), "cover.png")
			dbtest.WritePNG(t, pngPath, 8, 8)
			ingested, err := ingest.File(c, pngPath, userID)
			if err != nil {
				t.Fatal(err)
			}
			art, err := runCreate(c, userID, artifacts.CreateInput{
				SourceID: src.ID, FileID: ingested.File.ID, Label: "Cover scan",
			})
			if err != nil {
				t.Fatal(err)
			}
			return art
		}
		setCover := func(sourceID, artID []byte) {
			t.Helper()
			cover, err := artifacts.Get(c, artID)
			if err != nil {
				t.Fatal(err)
			}
			if _, err := derivatives.EnsureThumbnail(c, cover.FileID); err != nil {
				t.Fatal(err)
			}
			coverMode, coverArtID, err := sources.NormalizeCover(c, sourceID, sources.CoverModeArtifact, artID)
			if err != nil {
				t.Fatal(err)
			}
			if _, _, err := writes.Run(c, writes.Op{Action: "set_source_cover", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sources.SetCover(tx, userID, sourceID, coverMode, coverArtID)
			}); err != nil {
				t.Fatal(err)
			}
		}
		t.Run("clears source cover row", func(t *testing.T) {
			coverArt := newCoverArtifact()
			setCover(src.ID, coverArt.ID)
			if err := runDelete(c, userID, coverArt.ID); err != nil {
				t.Fatal(err)
			}
			gotSrc, err := sources.Get(c, src.ID)
			if err != nil {
				t.Fatal(err)
			}
			if len(gotSrc.PrimaryArtifactID) != 0 || gotSrc.CoverMode != sources.CoverModeTypeIcon {
				t.Fatalf("cover after erase %+v", gotSrc)
			}
		})
		t.Run("records cover clear in revision", func(t *testing.T) {
			coverFor := func(sourceID []byte) artifacts.Artifact {
				t.Helper()
				pngPath := filepath.Join(t.TempDir(), "cover.png")
				dbtest.WritePNG(t, pngPath, 8, 8)
				ingested, err := ingest.File(c, pngPath, userID)
				if err != nil {
					t.Fatal(err)
				}
				art, err := runCreate(c, userID, artifacts.CreateInput{
					SourceID: sourceID, FileID: ingested.File.ID, Label: "Cover scan",
				})
				if err != nil {
					t.Fatal(err)
				}
				return art
			}
			src2, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Second Bible"})
			})
			if err != nil {
				t.Fatal(err)
			}
			coverArt2 := coverFor(src2.ID)
			setCover(src2.ID, coverArt2.ID)
			var wantFields map[string]rowchange.FieldDiff
			if _, err := writes.RunChanges(c, writes.Op{Action: "set_source_cover", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := sources.SetCover(tx, userID, src2.ID, sources.CoverModeTypeIcon, nil)
				if len(ch) == 1 {
					wantFields = ch[0].Fields
				}
				return ch, err
			}); err != nil {
				t.Fatal(err)
			}
			setCover(src2.ID, coverArt2.ID)
			coverArt := coverFor(src.ID)
			setCover(src.ID, coverArt.ID)
			var got []rowchange.Change
			if _, err := writes.RunChanges(c, writes.Op{Action: "delete_artifact", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				ch, err := artifacts.Delete(tx, userID, coverArt.ID)
				got = ch
				return ch, err
			}); err != nil {
				t.Fatal(err)
			}
			dbtest.RequireUpdateBeforeDelete(t, got, "artifact", "source", src.ID, wantFields)
		})
		t.Run("non-cover artifact emits no source change", func(t *testing.T) {
			plain, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Plain scan"})
			if err != nil {
				t.Fatal(err)
			}
			var got []rowchange.Change
			if _, err := writes.RunChanges(c, writes.Op{Action: "delete_artifact", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				ch, err := artifacts.Delete(tx, userID, plain.ID)
				got = ch
				return ch, err
			}); err != nil {
				t.Fatal(err)
			}
			for _, ch := range got {
				if ch.EntityType == "source" {
					t.Fatalf("unexpected source change %+v", ch)
				}
			}
		})
	})

	if err := runDelete(c, userID, make([]byte, 16)); !errors.Is(err, artifacts.ErrInvalid) {
		t.Fatalf("missing %v", err)
	}

	t.Run("releases its graph links", func(t *testing.T) {
		linked, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Linked"})
		if err != nil {
			t.Fatal(err)
		}
		if len(evidencegraphstest.ArtifactGraphs(t, c, linked.ID)) != 1 {
			t.Fatal("create did not link")
		}
		var got []rowchange.Change
		if _, err := writes.RunChanges(c, writes.Op{Action: "delete_artifact", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			changes, err := artifacts.Delete(tx, userID, linked.ID)
			got = changes
			return changes, err
		}); err != nil {
			t.Fatal(err)
		}
		if kinds := dbtest.ChangeKinds(got); len(kinds) != 2 || kinds[0] != "evidence_graph_artifact delete" || kinds[1] != "artifact delete" {
			t.Fatalf("changes %v", kinds)
		}
		if len(evidencegraphstest.ArtifactGraphs(t, c, linked.ID)) != 0 {
			t.Fatal("link row left")
		}
	})
}

func TestArtifactAttachFile(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
	})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Family Bible"})
	})
	if err != nil {
		t.Fatal(err)
	}
	db := dbtest.MustDB(t, c)
	mustFile := func(name string, data []byte) files.File {
		t.Helper()
		path := filepath.Join(t.TempDir(), name)
		if err := os.WriteFile(path, data, 0o644); err != nil {
			t.Fatal(err)
		}
		res, err := ingest.File(c, path, userID)
		if err != nil {
			t.Fatal(err)
		}
		return res.File
	}
	mustArtifact := func(label string, fileID []byte) artifacts.Artifact {
		t.Helper()
		a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: label, FileID: fileID})
		if err != nil {
			t.Fatal(err)
		}
		return a
	}
	stored := mustFile("a.bin", []byte("file-one"))
	other := mustFile("b.bin", []byte("file-two"))
	unknown, err := files.NewID()
	if err != nil {
		t.Fatal(err)
	}

	t.Run("AttachFile sets the File of a fileless Artifact with one change", func(t *testing.T) {
		a := mustArtifact("Fileless", nil)
		var changes []rowchange.Change
		_, err := writes.RunChanges(c, writes.Op{Action: "update_artifact", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				var err error
				changes, err = artifacts.AttachFile(tx, userID, a.ID, stored.ID)
				return changes, err
			})
		if err != nil {
			t.Fatal(err)
		}
		if got := dbtest.ChangeKinds(changes); !slices.Equal(got, []string{"artifact update"}) {
			t.Fatalf("changes %v", got)
		}
		got, err := artifacts.Get(c, a.ID)
		if err != nil || !bytes.Equal(got.FileID, stored.ID) {
			t.Fatalf("%v %+v", err, got)
		}
	})
	t.Run("AttachFile on an Artifact with a File is ErrFileAlreadyAttached", func(t *testing.T) {
		a := mustArtifact("Has file", stored.ID)
		if err := runAttach(c, userID, a.ID, other.ID); !errors.Is(err, artifacts.ErrFileAlreadyAttached) {
			t.Fatalf("got %v", err)
		}
	})
	t.Run("AttachFile of an id with no File row is ErrInvalid", func(t *testing.T) {
		a := mustArtifact("Fileless 2", nil)
		if err := runAttach(c, userID, a.ID, unknown); !errors.Is(err, artifacts.ErrInvalid) {
			t.Fatalf("got %v", err)
		}
	})
	t.Run("AttachFile on a missing Artifact is ErrInvalid", func(t *testing.T) {
		if err := runAttach(c, userID, unknown, stored.ID); !errors.Is(err, artifacts.ErrInvalid) {
			t.Fatalf("got %v", err)
		}
	})
	t.Run("Update relabels an Artifact whose File row is gone", func(t *testing.T) {
		gone := mustFile("gone.bin", []byte("file-gone"))
		a := mustArtifact("Damaged", gone.ID)
		dbtest.Damage(t, db, `DELETE FROM files WHERE id = ?`, gone.ID)
		a.Label = "Renamed"
		if err := runUpdate(c, userID, a); err != nil {
			t.Fatal(err)
		}
		got, err := artifacts.Get(c, a.ID)
		if err != nil || got.Label != "Renamed" {
			t.Fatalf("%v %+v", err, got)
		}
	})
	t.Run("Update gives a fileless Artifact no File", func(t *testing.T) {
		a := mustArtifact("Fileless 3", nil)
		a.FileID = other.ID
		if err := runUpdate(c, userID, a); !errors.Is(err, artifacts.ErrInvalid) {
			t.Fatalf("got %v", err)
		}
	})
	t.Run("Update replaces no File", func(t *testing.T) {
		a := mustArtifact("Has file 2", stored.ID)
		a.FileID = other.ID
		if err := runUpdate(c, userID, a); !errors.Is(err, artifacts.ErrFileAlreadyAttached) {
			t.Fatalf("got %v", err)
		}
	})
}

func TestArtifactDeletePurgesDisk(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
	})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Family Bible"})
	})
	if err != nil {
		t.Fatal(err)
	}

	objectPath := func(t *testing.T, f files.File) string {
		t.Helper()
		rel, err := files.StorageRelPath(f.ChecksumSHA256, f.MediaType)
		if err != nil {
			t.Fatal(err)
		}
		return filepath.Join(c.Dir(), filepath.FromSlash(rel))
	}

	t.Run("fileless leaves other objects", func(t *testing.T) {
		pngPath := filepath.Join(t.TempDir(), "keep.png")
		dbtest.WritePNG(t, pngPath, 8, 8)
		kept, err := ingest.File(c, pngPath, userID)
		if err != nil {
			t.Fatal(err)
		}
		fileless, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Physical"})
		if err != nil {
			t.Fatal(err)
		}
		if err := runDelete(c, userID, fileless.ID); err != nil {
			t.Fatal(err)
		}
		if _, err := files.Lookup(c, kept.File.ID); err != nil {
			t.Fatalf("unrelated file %v", err)
		}
		if _, err := os.Stat(objectPath(t, kept.File)); err != nil {
			t.Fatalf("unrelated object %v", err)
		}
	})

	t.Run("shared file keeps blob until last pointer", func(t *testing.T) {
		pngPath := filepath.Join(t.TempDir(), "share.png")
		dbtest.WritePNG(t, pngPath, 10, 10)
		ingested, err := ingest.File(c, pngPath, userID)
		if err != nil {
			t.Fatal(err)
		}
		path := objectPath(t, ingested.File)
		share1, err := runCreate(c, userID, artifacts.CreateInput{
			SourceID: src.ID, FileID: ingested.File.ID, Label: "Share 1",
		})
		if err != nil {
			t.Fatal(err)
		}
		share2, err := runCreate(c, userID, artifacts.CreateInput{
			SourceID: src.ID, FileID: ingested.File.ID, Label: "Share 2",
		})
		if err != nil {
			t.Fatal(err)
		}
		if err := runDelete(c, userID, share1.ID); err != nil {
			t.Fatal(err)
		}
		if _, err := files.LookupByChecksum(c, ingested.File.ChecksumSHA256); err != nil {
			t.Fatalf("shared row %v", err)
		}
		if _, err := os.Stat(path); err != nil {
			t.Fatalf("shared object %v", err)
		}
		if err := runDelete(c, userID, share2.ID); err != nil {
			t.Fatal(err)
		}
		if _, err := files.LookupByChecksum(c, ingested.File.ChecksumSHA256); !errors.Is(err, sql.ErrNoRows) {
			t.Fatalf("last pointer left row %v", err)
		}
		if _, err := os.Stat(path); !os.IsNotExist(err) {
			t.Fatalf("last pointer left object %v", err)
		}
	})

	t.Run("last pointer drops original and derivative", func(t *testing.T) {
		pngPath := filepath.Join(t.TempDir(), "cover.png")
		dbtest.WritePNG(t, pngPath, 32, 32)
		ingested, err := ingest.File(c, pngPath, userID)
		if err != nil {
			t.Fatal(err)
		}
		art, err := runCreate(c, userID, artifacts.CreateInput{
			SourceID: src.ID, FileID: ingested.File.ID, Label: "Cover scan",
		})
		if err != nil {
			t.Fatal(err)
		}
		thumb, err := derivatives.EnsureThumbnail(c, ingested.File.ID)
		if err != nil || thumb.Skipped {
			t.Fatalf("thumb %+v %v", thumb, err)
		}
		derived, err := files.Lookup(c, thumb.Link.DerivedFileID)
		if err != nil {
			t.Fatal(err)
		}
		origPath := objectPath(t, ingested.File)
		thumbPath := objectPath(t, derived)
		if _, err := os.Stat(origPath); err != nil {
			t.Fatal(err)
		}
		if _, err := os.Stat(thumbPath); err != nil {
			t.Fatal(err)
		}
		if err := runDelete(c, userID, art.ID); err != nil {
			t.Fatal(err)
		}
		if _, err := files.LookupByChecksum(c, ingested.File.ChecksumSHA256); !errors.Is(err, sql.ErrNoRows) {
			t.Fatalf("original row %v", err)
		}
		if _, err := files.LookupByChecksum(c, derived.ChecksumSHA256); !errors.Is(err, sql.ErrNoRows) {
			t.Fatalf("derived row %v", err)
		}
		if _, err := os.Stat(origPath); !os.IsNotExist(err) {
			t.Fatalf("original object %v", err)
		}
		if _, err := os.Stat(thumbPath); !os.IsNotExist(err) {
			t.Fatalf("derived object %v", err)
		}
	})

	t.Run("prunes empty shard folders", func(t *testing.T) {
		pngPath := filepath.Join(t.TempDir(), "shard.png")
		dbtest.WritePNG(t, pngPath, 40, 40)
		ingested, err := ingest.File(c, pngPath, userID)
		if err != nil {
			t.Fatal(err)
		}
		art, err := runCreate(c, userID, artifacts.CreateInput{
			SourceID: src.ID, FileID: ingested.File.ID, Label: "Shard scan",
		})
		if err != nil {
			t.Fatal(err)
		}
		thumb, err := derivatives.EnsureThumbnail(c, ingested.File.ID)
		if err != nil || thumb.Skipped {
			t.Fatalf("thumb %+v %v", thumb, err)
		}
		derived, err := files.Lookup(c, thumb.Link.DerivedFileID)
		if err != nil {
			t.Fatal(err)
		}
		var paths []string
		for _, f := range []files.File{ingested.File, derived} {
			path := objectPath(t, f)
			entries, err := os.ReadDir(filepath.Dir(path))
			if err != nil || len(entries) != 1 {
				t.Fatalf("shard folder of %s holds %d entries, %v", filepath.Base(path), len(entries), err)
			}
			paths = append(paths, path)
		}
		if err := runDelete(c, userID, art.ID); err != nil {
			t.Fatal(err)
		}
		for _, path := range paths {
			for _, p := range []string{path, filepath.Dir(path), filepath.Dir(filepath.Dir(path))} {
				if _, err := os.Lstat(p); !os.IsNotExist(err) {
					t.Fatalf("%s still exists: %v", strings.TrimPrefix(p, c.Dir()), err)
				}
			}
		}
	})
}

// TestArtifactDeleteKeepsSharedThumbnail is AC-1.1 and AC-1.2: two Artifacts on
// different Files whose thumbnails are one derived File keep that thumbnail
// until the second Artifact goes.
func TestArtifactDeleteKeepsSharedThumbnail(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Family Bible"})
	})
	if err != nil {
		t.Fatal(err)
	}

	db := dbtest.MustDB(t, c)
	insert := func(tx *sql.Tx, sum string) files.File {
		t.Helper()
		id, err := files.NewID()
		if err != nil {
			t.Fatal(err)
		}
		f := files.File{ID: id, ChecksumSHA256: sum, MediaType: "image/jpeg", ByteSize: 4}
		if err := files.Insert(tx, f); err != nil {
			t.Fatal(err)
		}
		rel, err := files.StorageRelPath(sum, "image/jpeg")
		if err != nil {
			t.Fatal(err)
		}
		path := filepath.Join(c.Dir(), filepath.FromSlash(rel))
		if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, []byte("jpeg"), 0o644); err != nil {
			t.Fatal(err)
		}
		return f
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	fileA := insert(tx, strings.Repeat("a", 64))
	fileB := insert(tx, strings.Repeat("b", 64))
	thumb := insert(tx, strings.Repeat("d", 64))
	for _, source := range []files.File{fileA, fileB} {
		linkID, err := filederivatives.NewID()
		if err != nil {
			t.Fatal(err)
		}
		if err := filederivatives.Insert(tx, filederivatives.Link{
			ID: linkID, SourceFileID: source.ID, DerivedFileID: thumb.ID, DerivativeType: filederivatives.TypeThumbnail,
		}); err != nil {
			t.Fatal(err)
		}
	}
	if err := tx.Commit(); err != nil {
		t.Fatal(err)
	}
	artOne, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: fileA.ID, Label: "One"})
	if err != nil {
		t.Fatal(err)
	}
	artTwo, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: fileB.ID, Label: "Two"})
	if err != nil {
		t.Fatal(err)
	}
	onDisk := func(f files.File) bool {
		rel, err := files.StorageRelPath(f.ChecksumSHA256, f.MediaType)
		if err != nil {
			t.Fatal(err)
		}
		_, err = os.Stat(filepath.Join(c.Dir(), filepath.FromSlash(rel)))
		return err == nil
	}
	rows := func(q string, args ...any) int {
		t.Helper()
		var n int
		if err := db.QueryRow(q, args...).Scan(&n); err != nil {
			t.Fatal(err)
		}
		return n
	}

	if err := runDelete(c, userID, artOne.ID); err != nil {
		t.Fatal(err)
	}
	if rows(`SELECT COUNT(*) FROM files WHERE id = ?`, fileA.ID) != 0 || onDisk(fileA) {
		t.Fatal("File A should be gone with its object")
	}
	if rows(`SELECT COUNT(*) FROM files WHERE id = ?`, thumb.ID) != 1 || !onDisk(thumb) {
		t.Fatal("the shared thumbnail was released")
	}
	if rows(`SELECT COUNT(*) FROM file_derivatives WHERE source_file_id = ? AND derived_file_id = ?`, fileB.ID, thumb.ID) != 1 {
		t.Fatal("the other Artifact lost its thumbnail link")
	}

	if err := runDelete(c, userID, artTwo.ID); err != nil {
		t.Fatal(err)
	}
	if rows(`SELECT COUNT(*) FROM files`) != 0 || rows(`SELECT COUNT(*) FROM file_derivatives`) != 0 {
		t.Fatal("rows left after the second delete")
	}
	for name, f := range map[string]files.File{"B": fileB, "thumbnail": thumb} {
		if onDisk(f) {
			t.Fatalf("object %s left on disk", name)
		}
	}
}

func TestArtifactUpdateGraphs(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	userRef, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", userRef); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Family Bible"})
	})
	if err != nil {
		t.Fatal(err)
	}
	def := evidencegraphstest.SoleGraph(t, c, src.ID).ID
	// Q stays in both graphs throughout, so no unlink here is a graph's last.
	q, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Q"})
	if err != nil {
		t.Fatal(err)
	}
	jones := evidencegraphstest.Create(t, c, userID, src.ID, "Jones", q.ID).ID
	revisions := func() int {
		db := dbtest.MustDB(t, c)
		var n int
		if err := db.QueryRow(`SELECT COUNT(*) FROM audit_transactions`).Scan(&n); err != nil {
			t.Fatal(err)
		}
		return n
	}
	newPage := func(label string, graphs ...[]byte) artifacts.Artifact {
		a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: label, Graphs: evidencegraphs.GraphLinks{Given: true, IDs: graphs}})
		if err != nil {
			t.Fatal(err)
		}
		return a
	}
	update := func(a artifacts.Artifact, links evidencegraphs.GraphLinks) ([]string, int, error) {
		before := revisions()
		var kinds []string
		_, err := writes.RunChanges(c, writes.Op{Action: "update_artifact", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			changes, err := artifacts.Update(tx, userID, a, links)
			kinds = dbtest.ChangeKinds(changes)
			return changes, err
		})
		return kinds, revisions() - before, err
	}
	label := func(id []byte) string {
		got, err := artifacts.Get(c, id)
		if err != nil {
			t.Fatal(err)
		}
		return got.Label
	}
	sameLinks := func(t *testing.T, id []byte, want ...[]byte) {
		t.Helper()
		got := evidencegraphstest.ArtifactGraphs(t, c, id)
		if len(got) != len(want) {
			t.Fatalf("linked %x, want %x", got, want)
		}
		for _, w := range want {
			if !database.ContainsBlobID(got, w) {
				t.Fatalf("linked %x, want %x", got, want)
			}
		}
	}

	t.Run("label and links are one revision", func(t *testing.T) {
		p := newPage("P", def)
		p.Label = "P renamed"
		kinds, revs, err := update(p, evidencegraphs.GraphLinks{Given: true, IDs: [][]byte{jones}})
		if err != nil {
			t.Fatal(err)
		}
		want := []string{"artifact update", "evidence_graph_artifact create", "evidence_graph_artifact delete"}
		if strings.Join(kinds, ",") != strings.Join(want, ",") || revs != 1 {
			t.Fatalf("changes %v, %d revisions", kinds, revs)
		}
		sameLinks(t, p.ID, jones)
	})
	t.Run("given and empty drops links of an Artifact without Citations", func(t *testing.T) {
		p := newPage("P2", def, jones)
		kinds, revs, err := update(p, evidencegraphs.GraphLinks{Given: true})
		if err != nil {
			t.Fatal(err)
		}
		want := []string{"evidence_graph_artifact delete", "evidence_graph_artifact delete"}
		if strings.Join(kinds, ",") != strings.Join(want, ",") || revs != 1 {
			t.Fatalf("changes %v, %d revisions", kinds, revs)
		}
		sameLinks(t, p.ID)
	})
	t.Run("zero links leave the links alone", func(t *testing.T) {
		p := newPage("P3", def, jones)
		p.Label = "P3 renamed"
		kinds, _, err := update(p, evidencegraphs.GraphLinks{})
		if err != nil {
			t.Fatal(err)
		}
		if strings.Join(kinds, ",") != "artifact update" {
			t.Fatalf("changes %v", kinds)
		}
		sameLinks(t, p.ID, def, jones)
	})
	t.Run("a refused unlink rolls back the label", func(t *testing.T) {
		p := newPage("P4", def)
		if _, err := citationstest.Create(c, userID, citations.CreateInput{GraphID: def, ArtifactID: p.ID}); err != nil {
			t.Fatal(err)
		}
		p.Label = "P4 renamed"
		before := revisions()
		_, _, err := update(p, evidencegraphs.GraphLinks{Given: true})
		if !errors.Is(err, evidencegraphs.ErrArtifactInUse) {
			t.Fatalf("got %v", err)
		}
		if label(p.ID) != "P4" || revisions() != before {
			t.Fatalf("label %q, revisions %d -> %d", label(p.ID), before, revisions())
		}
		sameLinks(t, p.ID, def)
	})
}

func runCreate(c *database.Catalog, userID []byte, in artifacts.CreateInput) (artifacts.Artifact, error) {
	a, _, err := writes.Run(c, writes.Op{Action: "create_artifact", UserID: userID},
		func(tx *database.Tx) (artifacts.Artifact, []rowchange.Change, error) {
			return artifacts.Create(tx, userID, in)
		})
	return a, err
}

func runUpdate(c *database.Catalog, userID []byte, a artifacts.Artifact) error {
	_, err := writes.RunChanges(c, writes.Op{Action: "update_artifact", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			return artifacts.Update(tx, userID, a, evidencegraphs.GraphLinks{})
		})
	return err
}

func runAttach(c *database.Catalog, userID, artifactID, fileID []byte) error {
	_, err := writes.RunChanges(c, writes.Op{Action: "update_artifact", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			return artifacts.AttachFile(tx, userID, artifactID, fileID)
		})
	return err
}

func runDelete(c *database.Catalog, userID, id []byte) error {
	_, err := writes.RunChanges(c, writes.Op{Action: "delete_artifact", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			return artifacts.Delete(tx, userID, id)
		})
	return err
}

func TestGetManyTx(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Bible"})
	})
	if err != nil {
		t.Fatal(err)
	}
	var made []artifacts.Artifact
	for _, label := range []string{"One", "Two"} {
		a, _, err := createChanges(t, c, artifacts.CreateInput{SourceID: src.ID, Label: label})
		if err != nil {
			t.Fatal(err)
		}
		made = append(made, a)
	}
	db := dbtest.MustDB(t, c)
	getMany := func(ids [][]byte) map[string]artifacts.Artifact {
		t.Helper()
		tx, err := db.Begin()
		if err != nil {
			t.Fatal(err)
		}
		defer func() { _ = tx.Rollback() }()
		got, err := artifacts.GetManyTx(tx, ids)
		if err != nil {
			t.Fatal(err)
		}
		return got
	}
	got := getMany([][]byte{made[0].ID, made[1].ID, made[0].ID, make([]byte, 16)})
	if len(got) != 2 {
		t.Fatalf("got %d, want 2: %+v", len(got), got)
	}
	for _, want := range made {
		if g := got[string(want.ID)]; g.Label != want.Label || !bytes.Equal(g.ID, want.ID) {
			t.Errorf("%s = %+v, want %+v", want.Label, g, want)
		}
	}
	if got := getMany(nil); got == nil || len(got) != 0 {
		t.Fatalf("no ids: got %+v, want an empty map", got)
	}
}

// TestArtifactDeleteAuditsFile is AC-1.5 to AC-1.7: a delete records the delete
// of the File the Artifact held when nothing else holds it, and nothing for a
// File another Artifact holds or for a thumbnail.
func TestArtifactDeleteAuditsFile(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Family Bible"})
	})
	if err != nil {
		t.Fatal(err)
	}
	deleteChanges := func(t *testing.T, id []byte) []rowchange.Change {
		t.Helper()
		var got []rowchange.Change
		_, err := writes.RunChanges(c, writes.Op{Action: "delete_artifact", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			var err error
			got, err = artifacts.Delete(tx, userID, id)
			return got, err
		})
		if err != nil {
			t.Fatal(err)
		}
		// Its facet rows come first; the changes under test are the Artifact's
		// and the Files'.
		var own []rowchange.Change
		for _, ch := range got {
			if ch.EntityType == "artifact" || ch.EntityType == "file" {
				own = append(own, ch)
			}
		}
		return own
	}
	ingestPNG := func(t *testing.T, name string, size int) files.File {
		t.Helper()
		path := filepath.Join(t.TempDir(), name)
		dbtest.WritePNG(t, path, size, size)
		res, err := ingest.File(c, path, userID)
		if err != nil {
			t.Fatal(err)
		}
		return res.File
	}
	newArtifact := func(t *testing.T, fileID []byte, label string) artifacts.Artifact {
		t.Helper()
		a, err := runCreate(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: fileID, Label: label})
		if err != nil {
			t.Fatal(err)
		}
		return a
	}

	tests := []struct {
		name string
		run  func(t *testing.T)
	}{
		{"AC-1.5 the File no other row holds is recorded", func(t *testing.T) {
			f := ingestPNG(t, "own.png", 12)
			got := deleteChanges(t, newArtifact(t, f.ID, "Own").ID)
			if want := []string{"artifact delete", "file delete"}; !slices.Equal(dbtest.ChangeKinds(got), want) {
				t.Fatalf("changes %v want %v", dbtest.ChangeKinds(got), want)
			}
			fc := got[1]
			if string(fc.EntityID) != string(f.ID) {
				t.Fatalf("file id %x want %x", fc.EntityID, f.ID)
			}
			for key, v := range files.RowMap(f) {
				if fc.Fields[key].Old != v || fc.Fields[key].New != nil {
					t.Fatalf("field %s = %+v want old %v", key, fc.Fields[key], v)
				}
			}
			if len(fc.Fields) != len(files.RowMap(f)) {
				t.Fatalf("fields %v", fc.Fields)
			}
		}},
		{"AC-1.6 a File another Artifact holds stays", func(t *testing.T) {
			f := ingestPNG(t, "shared.png", 14)
			first := newArtifact(t, f.ID, "First")
			newArtifact(t, f.ID, "Second")
			got := deleteChanges(t, first.ID)
			if want := []string{"artifact delete"}; !slices.Equal(dbtest.ChangeKinds(got), want) {
				t.Fatalf("changes %v want %v", dbtest.ChangeKinds(got), want)
			}
			if _, err := files.Lookup(c, f.ID); err != nil {
				t.Fatalf("File row: %v", err)
			}
		}},
		{"AC-1.7 a thumbnail goes unrecorded", func(t *testing.T) {
			f := ingestPNG(t, "thumbed.png", 32)
			art := newArtifact(t, f.ID, "Thumbed")
			thumb, err := derivatives.EnsureThumbnail(c, f.ID)
			if err != nil || thumb.Skipped {
				t.Fatalf("thumb %+v %v", thumb, err)
			}
			got := deleteChanges(t, art.ID)
			if want := []string{"artifact delete", "file delete", "file delete"}; !slices.Equal(dbtest.ChangeKinds(got), want) {
				t.Fatalf("changes %v want %v", dbtest.ChangeKinds(got), want)
			}
			if string(got[1].EntityID) != string(f.ID) || got[1].Unaudited {
				t.Fatalf("recorded %x (Unaudited %v), want the Artifact's File %x", got[1].EntityID, got[1].Unaudited, f.ID)
			}
			if string(got[2].EntityID) != string(thumb.Link.DerivedFileID) || !got[2].Unaudited {
				t.Fatalf("thumbnail change %x (Unaudited %v), want the thumbnail's File, marked", got[2].EntityID, got[2].Unaudited)
			}
			if _, err := files.Lookup(c, thumb.Link.DerivedFileID); !errors.Is(err, sql.ErrNoRows) {
				t.Fatalf("thumbnail row left: %v", err)
			}
		}},
	}
	for _, tt := range tests {
		t.Run(tt.name, tt.run)
	}
}
