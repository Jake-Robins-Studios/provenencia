package writes_test

import (
	"bytes"
	"database/sql"
	"errors"
	"fmt"
	"strings"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectpositions"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab/subjectvocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"github.com/google/uuid"
)

func TestRunRollsBack(t *testing.T) {
	c := newCatalog(t)
	id := mustID(t)
	userRef := mustRef(t)
	ran := false
	_, err := writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
		tx.AfterCommit(func() { ran = true })
		if _, err := tx.Exec(`INSERT INTO users (id, display_name, ref) VALUES (?, ?, ?)`, id, "Ada", userRef); err != nil {
			return nil, err
		}
		return nil, errors.New("fail")
	})
	if err == nil || err.Error() != "fail" {
		t.Fatalf("err %v", err)
	}
	if ran {
		t.Fatal("AfterCommit ran")
	}
	if _, err := users.Lookup(c, id); !errors.Is(err, sql.ErrNoRows) {
		t.Fatalf("user %v", err)
	}
	if n := dbtest.Revisions(t, dbtest.MustDB(t, c)); n != 0 {
		t.Fatalf("audit rows %d", n)
	}
}

func TestRunChanges(t *testing.T) {
	tests := []struct {
		name     string
		fn       func(t *testing.T) func(tx *database.Tx) ([]rowchange.Change, error)
		wantErr  string
		wantRev  bool
		wantRows int
		notices  int
	}{
		{"one audited change", func(t *testing.T) func(tx *database.Tx) ([]rowchange.Change, error) {
			return func(tx *database.Tx) ([]rowchange.Change, error) { return oneWrite(t, tx), nil }
		}, "", true, 1, 1},
		{"closure error", func(t *testing.T) func(tx *database.Tx) ([]rowchange.Change, error) {
			return func(tx *database.Tx) ([]rowchange.Change, error) { return oneWrite(t, tx), errors.New("fail") }
		}, "fail", false, 0, 0},
		{"no change", func(t *testing.T) func(tx *database.Tx) ([]rowchange.Change, error) {
			return func(tx *database.Tx) ([]rowchange.Change, error) { return nil, nil }
		}, "", false, 0, 0},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c := newCatalog(t)
			l := &recListener{}
			c.Listen(l)
			res, err := writes.RunChanges(c, writes.Op{Action: "test"}, tt.fn(t))
			if tt.wantErr != "" {
				if err == nil || err.Error() != tt.wantErr {
					t.Fatalf("err %v, want %q", err, tt.wantErr)
				}
			} else if err != nil {
				t.Fatal(err)
			}
			if (res.Revision != 0) != tt.wantRev {
				t.Fatalf("revision %d, want recorded %v", res.Revision, tt.wantRev)
			}
			if !tt.wantRev && (res.At != "" || res.Effects.SummaryDeps != nil) {
				t.Fatalf("result %+v, want zero", res)
			}
			if n := dbtest.Revisions(t, dbtest.MustDB(t, c)); n != tt.wantRows {
				t.Fatalf("audit rows %d, want %d", n, tt.wantRows)
			}
			if l.notices != tt.notices {
				t.Fatalf("notices %d, want %d", l.notices, tt.notices)
			}
		})
	}
}

func TestRunSkipsEmptyChanges(t *testing.T) {
	c := newCatalog(t)
	ran := false
	got, res, err := writes.Run(c, writes.Op{Action: "test"}, func(tx *database.Tx) (string, []rowchange.Change, error) {
		tx.AfterCommit(func() { ran = true })
		return "kept", nil, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if got != "kept" || res.Revision != 0 || ran {
		t.Fatalf("got %q rev %d after %v", got, res.Revision, ran)
	}
	if n := dbtest.Revisions(t, dbtest.MustDB(t, c)); n != 0 {
		t.Fatalf("audit rows %d", n)
	}
}

// TestRunCountsRows pins verify mode's row count: a write fails, before it
// commits, when the audited rows it added or removed differ from the create and
// delete changes it returned. Updates are not compared.
func TestRunCountsRows(t *testing.T) {
	const sum = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
	insert := func(t *testing.T, tx *database.Tx, id []byte) {
		t.Helper()
		if _, err := tx.Exec(`INSERT INTO files (id, checksum_sha256, media_type, byte_size) VALUES (?, ?, 'image/png', 1)`, id, sum); err != nil {
			t.Fatal(err)
		}
	}
	fileCreate := func(id []byte) rowchange.Change {
		return rowchange.Created("file", id, files.RowMap(files.File{ID: id, ChecksumSHA256: sum, MediaType: "image/png", ByteSize: 1}))
	}
	// A subject_position change is unaudited and names a row the write never
	// wrote, so it stands in for "some other change".
	other := func() rowchange.Change {
		return rowchange.Created("subject_position", make([]byte, 16), map[string]any{"id": "x"})
	}
	tests := []struct {
		name    string
		verify  string
		before  bool // a files row exists before the write
		write   func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change
		wantErr string
		want    int // files rows after
	}{
		{"AC-1.1 row and its create", "1", false, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			insert(t, tx, id)
			return []rowchange.Change{fileCreate(id)}
		}, "", 1},
		{"AC-1.2 row with another change", "1", false, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			insert(t, tx, id)
			return []rowchange.Change{other()}
		}, "files: 1 added, 0 removed, recorded 0 created, 0 deleted", 0},
		{"AC-1.3 delete with no change", "1", true, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			if _, err := tx.Exec(`DELETE FROM files WHERE id = ?`, id); err != nil {
				t.Fatal(err)
			}
			return []rowchange.Change{other()}
		}, "files: 0 added, 1 removed, recorded 0 created, 0 deleted", 1},
		{"AC-1.4 create with no row", "1", false, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			return []rowchange.Change{fileCreate(id)}
		}, "files: 0 added, 0 removed, recorded 1 created, 0 deleted", 0},
		{"AC-1.5 row added and removed", "1", false, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			insert(t, tx, id)
			if _, err := tx.Exec(`DELETE FROM files WHERE id = ?`, id); err != nil {
				t.Fatal(err)
			}
			return []rowchange.Change{other()}
		}, "", 0},
		{"AC-1.6 update only", "1", true, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			if _, err := tx.Exec(`UPDATE files SET original_filename = 'a.png' WHERE id = ?`, id); err != nil {
				t.Fatal(err)
			}
			return nil
		}, "", 1},
		{"AC-1.7 row and no change", "1", false, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			insert(t, tx, id)
			return nil
		}, "files: 1 added, 0 removed, recorded 0 created, 0 deleted", 0},
		{"AC-1.8 verify off", "0", false, func(t *testing.T, tx *database.Tx, id []byte) []rowchange.Change {
			insert(t, tx, id)
			return []rowchange.Change{other()}
		}, "", 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Setenv("PROVENENCIA_GRAPH_VERIFY", tt.verify)
			c := newCatalog(t)
			id := mustID(t)
			db := dbtest.MustDB(t, c)
			if tt.before {
				if _, err := db.Exec(`INSERT INTO files (id, checksum_sha256, media_type, byte_size) VALUES (?, ?, 'image/png', 1)`, id, sum); err != nil {
					t.Fatal(err)
				}
			}
			_, err := writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
				return tt.write(t, tx, id), nil
			})
			if tt.wantErr == "" {
				if err != nil {
					t.Fatal(err)
				}
			} else if !errors.Is(err, writes.ErrUnrecordedRow) || !strings.Contains(err.Error(), tt.wantErr) {
				t.Fatalf("err %v, want ErrUnrecordedRow containing %q", err, tt.wantErr)
			}
			var n int
			if err := db.QueryRow(`SELECT COUNT(*) FROM files`).Scan(&n); err != nil {
				t.Fatal(err)
			}
			if n != tt.want {
				t.Fatalf("files rows %d, want %d", n, tt.want)
			}
		})
	}
}

func TestRunUnauditedOnlyCommits(t *testing.T) {
	c := newCatalog(t)
	sourceID := mustID(t)
	derivedID := mustID(t)
	linkID := mustID(t)
	ran := false
	// The Files exist before the write, so the write adds no audited row.
	if _, err := dbtest.MustDB(t, c).Exec(
		`INSERT INTO files (id, checksum_sha256, media_type, byte_size) VALUES (?, ?, 'image/png', 1), (?, ?, 'image/jpeg', 2)`,
		sourceID, "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
		derivedID, "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
	); err != nil {
		t.Fatal(err)
	}
	res, err := writes.RunChanges(c, writes.Op{}, func(tx *database.Tx) ([]rowchange.Change, error) {
		tx.AfterCommit(func() { ran = true })
		if _, err := tx.Exec(
			`INSERT INTO file_derivatives (id, source_file_id, derived_file_id, derivative_type) VALUES (?, ?, ?, 'thumbnail')`,
			linkID, sourceID, derivedID,
		); err != nil {
			return nil, err
		}
		uid, err := uuid.FromBytes(linkID)
		if err != nil {
			return nil, err
		}
		return []rowchange.Change{{
			EntityType: "file_derivative",
			EntityID:   linkID,
			Action:     rowchange.ActionCreate,
			Fields: map[string]rowchange.FieldDiff{
				"id": {Old: nil, New: uid.String()},
			},
		}}, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if res.Revision != 0 || !ran {
		t.Fatalf("rev %d after %v", res.Revision, ran)
	}
	db := dbtest.MustDB(t, c)
	var n int
	if err := db.QueryRow(`SELECT COUNT(*) FROM file_derivatives WHERE id = ?`, linkID).Scan(&n); err != nil {
		t.Fatal(err)
	}
	if n != 1 {
		t.Fatalf("links %d", n)
	}
	if n := dbtest.Revisions(t, dbtest.MustDB(t, c)); n != 0 {
		t.Fatalf("audit rows %d", n)
	}
}

func TestRunMixedOmitsUnaudited(t *testing.T) {
	c := newCatalog(t)
	userID := mustID(t)
	if err := users.Upsert(c, userID, "Ada", mustRef(t)); err != nil {
		t.Fatal(err)
	}
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
	})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID},
		func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
			return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "A"})
		})
	if err != nil {
		t.Fatal(err)
	}
	person, err := subjecttypes.Lookup(c, "person", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	graph := evidencegraphstest.SoleGraph(t, c, src.ID).ID
	sub, res, err := writes.Run(c, writes.Op{Action: "create_subject", UserID: userID},
		func(tx *database.Tx) (subjects.Subject, []rowchange.Change, error) {
			return subjects.Create(tx, userID, subjects.CreateInput{
				GraphID: graph, SubjectTypeID: person.ID, Label: "Ada",
			}, &subjects.Placement{GridX: 1, GridY: 2})
		})
	if err != nil {
		t.Fatal(err)
	}
	if res.Revision == 0 {
		t.Fatal("expected a revision")
	}
	db := dbtest.MustDB(t, c)
	var entity string
	if err := db.QueryRow(`SELECT entity_type FROM audit_changes WHERE audit_transaction_id = (
		SELECT id FROM audit_transactions WHERE revision = ?)`, res.Revision).Scan(&entity); err != nil {
		t.Fatal(err)
	}
	if entity != "subject" {
		t.Fatalf("audit entity %q", entity)
	}
	var n int
	if err := db.QueryRow(`SELECT COUNT(*) FROM audit_changes WHERE audit_transaction_id = (
		SELECT id FROM audit_transactions WHERE revision = ?)`, res.Revision).Scan(&n); err != nil {
		t.Fatal(err)
	}
	if n != 1 {
		t.Fatalf("audit changes %d", n)
	}
	pos, err := subjectpositions.Get(c, sub.ID)
	if err != nil {
		t.Fatal(err)
	}
	if pos.GridX != 1 || pos.GridY != 2 {
		t.Fatalf("position %+v", pos)
	}
}

func TestRunAfterCommitAndReentry(t *testing.T) {
	c := newCatalog(t)
	var inner error
	got, res, err := writes.Run(c, writes.Op{Action: "test"}, func(tx *database.Tx) (int, []rowchange.Change, error) {
		tx.AfterCommit(func() {
			_, _, inner = writes.Run(c, writes.Op{Action: "test"}, func(tx *database.Tx) (int, []rowchange.Change, error) {
				return 0, oneWrite(t, tx), nil
			})
		})
		return 7, oneWrite(t, tx), nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if got != 7 || res.Revision == 0 {
		t.Fatalf("got %d rev %d", got, res.Revision)
	}
	if !errors.Is(inner, database.ErrWriteReentry) {
		t.Fatalf("inner %v", inner)
	}
}

func TestRunRefusesReentry(t *testing.T) {
	c := newCatalog(t)
	var inner error
	_, err := writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
		_, inner = writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
			return nil, nil
		})
		return nil, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if !errors.Is(inner, database.ErrWriteReentry) {
		t.Fatalf("inner %v", inner)
	}
}

func TestRunRefusesReadInWrite(t *testing.T) {
	tests := []struct {
		name string
		warm bool
		read func(c *database.Catalog, tx *database.Tx) error
		want error
	}{
		{"graph vocabulary", false, func(c *database.Catalog, tx *database.Tx) error {
			_, err := c.Graph().Vocabulary()
			return err
		}, database.ErrReadInWrite},
		{"catalog handle", false, func(c *database.Catalog, tx *database.Tx) error {
			_, err := c.DB()
			return err
		}, database.ErrReadInWrite},
		{"graph QueryRow", false, func(c *database.Catalog, tx *database.Tx) error {
			var n int
			return c.Graph().QueryRow("SELECT 1").Scan(&n)
		}, database.ErrReadInWrite},
		{"graph Query", false, func(c *database.Catalog, tx *database.Tx) error {
			rows, err := c.Graph().Query("SELECT 1")
			if rows != nil {
				_ = rows.Close()
			}
			return err
		}, database.ErrReadInWrite},
		{"graph Verify", true, func(c *database.Catalog, tx *database.Tx) error {
			return c.Graph().Verify()
		}, database.ErrReadInWrite},
		{"write's own graph", false, func(c *database.Catalog, tx *database.Tx) error {
			_, err := graphcache.Over(tx.Tx).Vocabulary()
			return err
		}, nil},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c := newCatalog(t)
			if tt.warm {
				if _, err := c.Graph().Vocabulary(); err != nil {
					t.Fatal(err)
				}
			} else {
				c.Graph().Drop()
			}
			var got error
			done := make(chan error, 1)
			go func() {
				_, err := writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
					got = tt.read(c, tx)
					return oneWrite(t, tx), nil
				})
				done <- err
			}()
			select {
			case err := <-done:
				if err != nil {
					t.Fatal(err)
				}
			case <-time.After(time.Second):
				t.Fatal("hung")
			}
			if tt.want == nil && got != nil {
				t.Fatalf("read %v", got)
			}
			if tt.want != nil && !errors.Is(got, tt.want) {
				t.Fatalf("read %v, want %v", got, tt.want)
			}
		})
	}
}

func TestRunReadsAfterCommit(t *testing.T) {
	readCatalog := func(c *database.Catalog) error {
		if _, err := c.Graph().Vocabulary(); err != nil {
			return err
		}
		return queryOne(c)
	}
	t.Run("after commit step", func(t *testing.T) {
		c := newCatalog(t)
		c.Graph().Drop()
		var got error
		_, err := writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
			tx.AfterCommit(func() { got = readCatalog(c) })
			return oneWrite(t, tx), nil
		})
		if err != nil || got != nil {
			t.Fatalf("err %v read %v", err, got)
		}
	})
	t.Run("commit listener", func(t *testing.T) {
		c := newCatalog(t)
		l := &queryListener{c: c}
		c.Listen(l)
		if _, err := writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
			return oneWrite(t, tx), nil
		}); err != nil {
			t.Fatal(err)
		}
		if l.calls != 1 || l.err != nil {
			t.Fatalf("calls %d err %v", l.calls, l.err)
		}
	})
	rollbacks := []struct {
		name string
		fn   func(tx *database.Tx) ([]rowchange.Change, error)
		want string
	}{
		{"closure error", func(tx *database.Tx) ([]rowchange.Change, error) { return oneWrite(t, tx), errors.New("fail") }, "fail"},
		{"no changes", func(tx *database.Tx) ([]rowchange.Change, error) { return nil, nil }, ""},
	}
	for _, tt := range rollbacks {
		t.Run(tt.name, func(t *testing.T) {
			c := newCatalog(t)
			_, err := writes.RunChanges(c, writes.Op{Action: "test"}, tt.fn)
			if tt.want == "" && err != nil || tt.want != "" && (err == nil || err.Error() != tt.want) {
				t.Fatalf("err %v", err)
			}
			if err := queryOne(c); err != nil {
				t.Fatal(err)
			}
		})
	}
}

func queryOne(c *database.Catalog) error {
	db, err := c.DB()
	if err != nil {
		return err
	}
	var n int
	return db.QueryRow("SELECT 1").Scan(&n)
}

// queryListener reads the catalog from OnCommit, which runs after COMMIT.
type queryListener struct {
	c     *database.Catalog
	calls int
	err   error
}

func (q *queryListener) OnCommit(effects.Commit) error {
	q.calls++
	q.err = queryOne(q.c)
	return nil
}

func (q *queryListener) Drop() {}

func TestRunDropsListeners(t *testing.T) {
	c := newCatalog(t)
	ok := &recListener{}
	bad := &recListener{fail: errors.New("nope")}
	c.Listen(ok)
	c.Listen(bad)
	got, res, err := writes.Run(c, writes.Op{Action: "test"}, func(tx *database.Tx) (string, []rowchange.Change, error) {
		return "saved", oneWrite(t, tx), nil
	})
	if err != nil {
		t.Fatalf("err %v", err)
	}
	if got != "saved" || res.Revision == 0 {
		t.Fatalf("got %q rev %d", got, res.Revision)
	}
	if ok.notices != 1 || bad.notices != 1 || ok.dropped != 1 || bad.dropped != 1 {
		t.Fatalf("ok %+v bad %+v", ok, bad)
	}
	if n := dbtest.Revisions(t, dbtest.MustDB(t, c)); n != 1 {
		t.Fatalf("audit rows %d", n)
	}
}

// TestRunReturnsVerifyMismatch: in verify mode a listener error that wraps
// graphcache.ErrVerify fails the call; the revision stays committed.
func TestRunReturnsVerifyMismatch(t *testing.T) {
	t.Setenv("PROVENENCIA_GRAPH_VERIFY", "1")
	c := newCatalog(t)
	c.Listen(&recListener{fail: fmt.Errorf("%w: %w", graphcache.ErrVerify, errors.New("labels differ"))})
	got, res, err := writes.Run(c, writes.Op{Action: "test"}, func(tx *database.Tx) (string, []rowchange.Change, error) {
		return "saved", oneWrite(t, tx), nil
	})
	if !errors.Is(err, graphcache.ErrVerify) {
		t.Fatalf("err %v, want one wrapping ErrVerify", err)
	}
	if got != "" || res.Revision != 0 {
		t.Fatalf("got %q rev %d, want zero values with the error", got, res.Revision)
	}
	if n := dbtest.Revisions(t, dbtest.MustDB(t, c)); n != 1 {
		t.Fatalf("audit rows %d, want the commit kept", n)
	}
}

// TestRunPanicAfterCommitIsSaved: a panic in a commit listener or an
// after-commit step is handled as a listener error is. The write returns as
// saved, every listener is dropped, and the revision stays.
func TestRunPanicAfterCommitIsSaved(t *testing.T) {
	for _, tc := range []struct {
		name     string
		listener bool
	}{
		{name: "listener", listener: true},
		{name: "after commit", listener: false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			c := newCatalog(t)
			ok := &recListener{}
			bad := &recListener{panics: tc.listener}
			after := &recListener{}
			c.Listen(ok)
			c.Listen(bad)
			c.Listen(after)
			laterStep := false
			got, res, err := writes.Run(c, writes.Op{Action: "test"}, func(tx *database.Tx) (string, []rowchange.Change, error) {
				if !tc.listener {
					tx.AfterCommit(func() { panic("after commit") })
					tx.AfterCommit(func() { laterStep = true })
				}
				return "saved", oneWrite(t, tx), nil
			})
			if err != nil {
				t.Fatalf("err %v", err)
			}
			if got != "saved" || res.Revision == 0 {
				t.Fatalf("got %q rev %d", got, res.Revision)
			}
			if ok.dropped != 1 || bad.dropped != 1 || after.dropped != 1 || after.notices != 0 {
				t.Fatalf("ok %+v bad %+v after %+v", ok, bad, after)
			}
			if !tc.listener && !laterStep {
				t.Fatal("a step after the panicking one did not run")
			}
			if n := dbtest.Revisions(t, dbtest.MustDB(t, c)); n != 1 {
				t.Fatalf("audit rows %d", n)
			}
		})
	}
}

// TestRunReportsCommitTime: the result carries the time audit stored for its
// revision, and a listener hears the same commit.
func TestRunReportsCommitTime(t *testing.T) {
	c := newCatalog(t)
	l := &recListener{}
	c.Listen(l)
	_, res, err := writes.Run(c, writes.Op{Action: "test"}, func(tx *database.Tx) (string, []rowchange.Change, error) {
		return "saved", oneWrite(t, tx), nil
	})
	if err != nil {
		t.Fatal(err)
	}
	db := dbtest.MustDB(t, c)
	var stored string
	if err := db.QueryRow(`SELECT created_at FROM audit_transactions WHERE revision = ?`, res.Revision).Scan(&stored); err != nil {
		t.Fatal(err)
	}
	if res.Revision == 0 || res.At == "" || res.At != stored {
		t.Fatalf("result rev %d at %q, stored %q", res.Revision, res.At, stored)
	}
	if l.last.Revision != res.Revision || l.last.At != res.At {
		t.Fatalf("listener heard %+v, result %+v", l.last, res)
	}
}

func TestPropertyTermRun(t *testing.T) {
	c := newCatalog(t)
	userID := mustID(t)
	if err := users.Upsert(c, userID, "Tester", mustRef(t)); err != nil {
		t.Fatal(err)
	}
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	prop, err := properties.Lookup(c, "event_type", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	before := dbtest.Count(t, dbtest.MustDB(t, c), `SELECT COUNT(*) FROM catalog_search_docs`)

	term, res, err := writes.Run(c, writes.Op{Action: "create_property_term", UserID: userID},
		func(tx *database.Tx) (propertyterms.Term, []rowchange.Change, error) {
			return propertyterms.Create(tx, userID, prop.ID, "Parish Register", "")
		})
	if err != nil {
		t.Fatal(err)
	}
	assertTermEffects(t, res)
	if dbtest.Count(t, dbtest.MustDB(t, c), `SELECT COUNT(*) FROM catalog_search_docs`) != before {
		t.Fatalf("search docs %d, was %d", dbtest.Count(t, dbtest.MustDB(t, c), `SELECT COUNT(*) FROM catalog_search_docs`), before)
	}
	action, scopes := auditAction(t, c, res.Revision)
	if action != "create_property_term" || scopes != 0 {
		t.Fatalf("action %q scopes %d", action, scopes)
	}

	same, quiet, err := writes.Run(c, writes.Op{Action: "update_property_term", UserID: userID},
		func(tx *database.Tx) (propertyterms.Term, []rowchange.Change, error) {
			return propertyterms.Update(tx, userID, term.ID, "Parish Register", "")
		})
	if err != nil {
		t.Fatal(err)
	}
	if quiet.Revision != 0 || !bytes.Equal(same.ID, term.ID) {
		t.Fatalf("unchanged rev %d", quiet.Revision)
	}

	edited, res, err := writes.Run(c, writes.Op{Action: "update_property_term", UserID: userID},
		func(tx *database.Tx) (propertyterms.Term, []rowchange.Change, error) {
			return propertyterms.Update(tx, userID, term.ID, "Parish Book", "")
		})
	if err != nil {
		t.Fatal(err)
	}
	if edited.Label != "Parish Book" {
		t.Fatalf("label %q", edited.Label)
	}
	assertTermEffects(t, res)
	action, scopes = auditAction(t, c, res.Revision)
	if action != "update_property_term" || scopes != 0 {
		t.Fatalf("action %q scopes %d", action, scopes)
	}
	if dbtest.Count(t, dbtest.MustDB(t, c), `SELECT COUNT(*) FROM catalog_search_docs`) != before {
		t.Fatalf("search docs %d, was %d", dbtest.Count(t, dbtest.MustDB(t, c), `SELECT COUNT(*) FROM catalog_search_docs`), before)
	}
}

func assertTermEffects(t *testing.T, res writes.Result) {
	t.Helper()
	if res.Revision == 0 || !res.Effects.Has(effects.ListPropertyVocabulary) || res.Effects.Structure || len(res.Effects.Handles) != 0 || len(res.Effects.Search) != 0 {
		t.Fatalf("rev %d effects %+v", res.Revision, res.Effects)
	}
}

type recListener struct {
	fail    error
	panics  bool
	notices int
	last    effects.Commit
	dropped int
}

func (r *recListener) OnCommit(c effects.Commit) error {
	r.notices++
	r.last = c
	if r.panics {
		panic("listener")
	}
	return r.fail
}

func (r *recListener) Drop() { r.dropped++ }

func newCatalog(t *testing.T) *database.Catalog {
	t.Helper()
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	return c
}

// oneWrite writes one audited row, a Source type, and returns its changes.
func oneWrite(t *testing.T, tx *database.Tx) []rowchange.Change {
	t.Helper()
	_, changes, err := sourcetypes.UpsertTx(tx, sourcetypes.Type{
		Key: "t-" + database.UUIDString(mustID(t)), Origin: vocabkey.OriginProvenencia, Label: "Book",
	}, nil)
	if err != nil {
		t.Fatal(err)
	}
	return changes
}

func mustID(t *testing.T) []byte {
	t.Helper()
	id, err := uuid.NewV7()
	if err != nil {
		t.Fatal(err)
	}
	return id[:]
}

func mustRef(t *testing.T) string {
	t.Helper()
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	return r
}

func auditAction(t *testing.T, c *database.Catalog, revision int64) (string, int) {
	t.Helper()
	db := dbtest.MustDB(t, c)
	var action string
	var id []byte
	if err := db.QueryRow(`SELECT id, action_type FROM audit_transactions WHERE revision = ?`, revision).Scan(&id, &action); err != nil {
		t.Fatal(err)
	}
	var scopes int
	if err := db.QueryRow(`SELECT COUNT(*) FROM audit_transaction_scopes WHERE audit_transaction_id = ?`, id).Scan(&scopes); err != nil {
		t.Fatal(err)
	}
	return action, scopes
}
