package deleteimpact_test

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/datevalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// ReleaseReplaced returns the audited delete of each row and File it released,
// and nothing when there is nothing to release.
func TestReleaseReplacedAudits(t *testing.T) {
	c, userID := testCatalog(t)
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
	})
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
	year := 1880
	dateID, _, err := datevalues.PutTx(sqlTx, nil, datevalue.Value{Kind: datevalue.KindPoint, StartYear: &year})
	if err != nil {
		t.Fatal(err)
	}
	srcID := []byte{9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9}
	if _, err := sqlTx.Exec(
		`INSERT INTO sources (id, ref, source_type_id, title, date_value_id) VALUES (?, 'SRC-AAAAA', ?, 'Deed', ?)`,
		srcID, typeID, dateID,
	); err != nil {
		t.Fatal(err)
	}
	fileID, err := files.NewID()
	if err != nil {
		t.Fatal(err)
	}
	if err := files.Insert(sqlTx, files.File{
		ID: fileID, ChecksumSHA256: "a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1",
		OriginalFilename: "page.png", MediaType: "image/png", ByteSize: 4,
	}); err != nil {
		t.Fatal(err)
	}
	if err := sqlTx.Commit(); err != nil {
		t.Fatal(err)
	}
	art, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: srcID, FileID: fileID, Label: "Page"})
	if err != nil {
		t.Fatal(err)
	}

	run := func(t *testing.T, fn func(tx *database.Tx) ([]rowchange.Change, error)) []rowchange.Change {
		t.Helper()
		var got []rowchange.Change
		_, err := writes.RunChanges(c, writes.Op{Action: "t", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				var err error
				got, err = fn(tx)
				return got, err
			})
		if err != nil {
			t.Fatal(err)
		}
		return got
	}
	count := func(t *testing.T, table string, id []byte) int {
		t.Helper()
		var n int
		if err := db.QueryRow(`SELECT COUNT(*) FROM `+table+` WHERE id = ?`, id).Scan(&n); err != nil {
			t.Fatal(err)
		}
		return n
	}

	t.Run("a malformed, empty or equal prev id is a no op", func(t *testing.T) {
		_, err := writes.RunChanges(c, writes.Op{Action: "t", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				for name, prev := range map[string][]byte{"malformed": {1, 2, 3}, "empty": nil, "equal": dateID} {
					chs, err := deleteimpact.ReleaseReplaced(tx, "sources.date_value_id", prev, dateID)
					if err != nil || len(chs) != 0 {
						t.Fatalf("%s: chs=%+v err=%v", name, chs, err)
					}
				}
				return nil, nil
			})
		if err != nil {
			t.Fatal(err)
		}
		if n := count(t, "date_values", dateID); n != 1 {
			t.Fatalf("row released early: n=%d", n)
		}
	})

	t.Run("a cleared File is one file delete", func(t *testing.T) {
		got := run(t, func(tx *database.Tx) ([]rowchange.Change, error) {
			if _, err := tx.Exec(`UPDATE artifacts SET file_id = NULL WHERE id = ?`, art.ID); err != nil {
				t.Fatal(err)
			}
			return deleteimpact.ReleaseReplaced(tx, "artifacts.file_id", fileID, nil)
		})
		if len(got) != 1 || got[0].EntityType != "file" || got[0].Action != rowchange.ActionDelete ||
			got[0].Fields["original_filename"].Old != "page.png" {
			t.Fatalf("changes %+v", got)
		}
		if n := count(t, "files", fileID); n != 0 {
			t.Fatalf("File left: n=%d", n)
		}
	})

	t.Run("a cleared date is one date_value delete", func(t *testing.T) {
		got := run(t, func(tx *database.Tx) ([]rowchange.Change, error) {
			if _, err := tx.Exec(`UPDATE sources SET date_value_id = NULL WHERE id = ?`, srcID); err != nil {
				t.Fatal(err)
			}
			return deleteimpact.ReleaseReplaced(tx, "sources.date_value_id", dateID, nil)
		})
		if len(got) != 1 || got[0].EntityType != "date_value" || got[0].Action != rowchange.ActionDelete ||
			got[0].Fields["start_year"].Old != 1880 || got[0].Fields["kind"].Old != datevalue.KindPoint || got[0].Fields["kind"].New != nil {
			t.Fatalf("changes %+v", got)
		}
		if n := count(t, "date_values", dateID); n != 0 {
			t.Fatalf("row left: n=%d", n)
		}
	})

	t.Run("a row already gone records nothing", func(t *testing.T) {
		got := run(t, func(tx *database.Tx) ([]rowchange.Change, error) {
			return deleteimpact.ReleaseReplaced(tx, "sources.date_value_id", dateID, nil)
		})
		if len(got) != 0 {
			t.Fatalf("changes %+v", got)
		}
	})
}
