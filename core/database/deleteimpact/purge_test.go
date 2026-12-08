package deleteimpact_test

import (
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"os"
	"path/filepath"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/objectstore"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// A release schedules the purge of the Files it freed; the caller passes no
// object list, and a rolled-back write removes nothing.
func TestReleaseSchedulesPurge(t *testing.T) {
	boom := errors.New("boom")
	// commitChange makes a write that changes no audited table commit; the
	// release's own changes follow it, so every row the write removed is
	// returned.
	commitChange := []rowchange.Change{{
		EntityType: "subject_position",
		EntityID:   make([]byte, 16),
		Action:     rowchange.ActionCreate,
	}}

	tests := []struct {
		name     string
		fail     bool
		release  func(t *testing.T, tx *database.Tx, artID, fileID []byte) []rowchange.Change
		wantGone bool
	}{
		{
			name: "ReleaseReplaced after the commit",
			release: func(t *testing.T, tx *database.Tx, artID, fileID []byte) []rowchange.Change {
				if _, err := tx.Exec(`UPDATE artifacts SET file_id = NULL WHERE id = ?`, artID); err != nil {
					t.Fatal(err)
				}
				got, err := deleteimpact.ReleaseReplaced(tx, "artifacts.file_id", fileID, nil)
				if err != nil {
					t.Fatal(err)
				}
				return got
			},
			wantGone: true,
		},
		{
			name: "ReleaseReplaced in a failed write",
			fail: true,
			release: func(t *testing.T, tx *database.Tx, artID, fileID []byte) []rowchange.Change {
				if _, err := tx.Exec(`UPDATE artifacts SET file_id = NULL WHERE id = ?`, artID); err != nil {
					t.Fatal(err)
				}
				got, err := deleteimpact.ReleaseReplaced(tx, "artifacts.file_id", fileID, nil)
				if err != nil {
					t.Fatal(err)
				}
				return got
			},
		},
		{
			name: "ReleaseOwner",
			release: func(t *testing.T, tx *database.Tx, artID, fileID []byte) []rowchange.Change {
				// releaseOwner deletes the artifacts row itself, so the parent
				// change balances the row count.
				var srcID []byte
				if err := tx.QueryRow(`SELECT source_id FROM artifacts WHERE id = ?`, artID).Scan(&srcID); err != nil {
					t.Fatal(err)
				}
				parent := rowchange.Deleted("artifact", artID, map[string]any{"id": database.UUIDString(artID), "source_id": database.UUIDString(srcID)})
				got, err := deleteimpact.ReleaseOwner(tx, catalogmodel.KindArtifact, artID, parent)
				if err != nil {
					t.Fatal(err)
				}
				return got
			},
			wantGone: true,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c, userID := testCatalog(t)
			typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
				Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
			})
			if err != nil {
				t.Fatal(err)
			}
			src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID},
				func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
					return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Deed"})
				})
			if err != nil {
				t.Fatal(err)
			}

			data := []byte("object bytes")
			sum := sha256.Sum256(data)
			checksum := hex.EncodeToString(sum[:])
			rel, err := files.StorageRelPath(checksum, "image/png")
			if err != nil {
				t.Fatal(err)
			}
			objPath := filepath.Join(c.Dir(), filepath.FromSlash(rel))
			if _, err := objectstore.WriteIfAbsent(c.Dir(), rel, checksum, data); err != nil {
				t.Fatal(err)
			}
			fileID, err := files.NewID()
			if err != nil {
				t.Fatal(err)
			}
			db, err := c.DB()
			if err != nil {
				t.Fatal(err)
			}
			sqlTx, err := db.Begin()
			if err != nil {
				t.Fatal(err)
			}
			if err := files.Insert(sqlTx, files.File{ID: fileID, ChecksumSHA256: checksum, MediaType: "image/png", ByteSize: int64(len(data))}); err != nil {
				t.Fatal(err)
			}
			if err := sqlTx.Commit(); err != nil {
				t.Fatal(err)
			}
			art, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, FileID: fileID, Label: "Page"})
			if err != nil {
				t.Fatal(err)
			}

			_, err = writes.RunChanges(c, writes.Op{Action: "t", UserID: userID},
				func(tx *database.Tx) ([]rowchange.Change, error) {
					got := tt.release(t, tx, art.ID, fileID)
					if tt.fail {
						return nil, boom
					}
					return append(slices.Clone(commitChange), got...), nil
				})
			if tt.fail != errors.Is(err, boom) || (!tt.fail && err != nil) {
				t.Fatalf("write err = %v", err)
			}

			_, statErr := os.Stat(objPath)
			objectGone := errors.Is(statErr, os.ErrNotExist)
			var rows int
			if err := db.QueryRow(`SELECT COUNT(*) FROM files WHERE id = ?`, fileID).Scan(&rows); err != nil {
				t.Fatal(err)
			}
			if tt.wantGone && (rows != 0 || !objectGone) {
				t.Fatalf("rows=%d objectGone=%v, want both gone", rows, objectGone)
			}
			if !tt.wantGone && (rows != 1 || objectGone) {
				t.Fatalf("rows=%d objectGone=%v, want both kept", rows, objectGone)
			}
		})
	}
}
