package database

import (
	"errors"
	"io/fs"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestCreateOpen(t *testing.T) {
	tests := []struct {
		name    string
		run     func(t *testing.T, parent string)
		wantErr error
	}{
		{
			name: "create layout application_id and empty users",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Robins Family.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				defer c.Close()
				dir := c.Dir()
				for _, rel := range []string{catalogFile, objectsDir, derivativesDir} {
					if _, err := os.Stat(filepath.Join(dir, rel)); err != nil {
						t.Fatalf("%s: %v", rel, err)
					}
				}
				var appID, ver, n int
				if err := c.db.QueryRow(`PRAGMA application_id`).Scan(&appID); err != nil {
					t.Fatal(err)
				}
				if appID != ApplicationID {
					t.Fatalf("application_id %d want %d", appID, ApplicationID)
				}
				if err := c.db.QueryRow(`PRAGMA user_version`).Scan(&ver); err != nil {
					t.Fatal(err)
				}
				if ver != formatVersion {
					t.Fatalf("user_version %d want %d", ver, formatVersion)
				}
				if err := c.db.QueryRow(`SELECT COUNT(*) FROM users`).Scan(&n); err != nil {
					t.Fatal(err)
				}
				if n != 0 {
					t.Fatalf("users count %d", n)
				}
			},
		},
		{
			name: "create fails if exists",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Dup.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				c.Close()
				_, err = Create(parent, "Dup.provenencia")
				if !errors.Is(err, ErrAlreadyExists) {
					t.Fatalf("got %v want %v", err, ErrAlreadyExists)
				}
			},
		},
		{
			name: "create requires provenencia suffix",
			run: func(t *testing.T, parent string) {
				_, err := Create(parent, "Robins Family")
				if !errors.Is(err, ErrInvalidFolderName) {
					t.Fatalf("got %v want %v", err, ErrInvalidFolderName)
				}
			},
		},
		{
			name: "open refuses missing sqlite",
			run: func(t *testing.T, parent string) {
				dir := filepath.Join(parent, "empty")
				if err := os.Mkdir(dir, 0o755); err != nil {
					t.Fatal(err)
				}
				_, err := Open(dir)
				if !errors.Is(err, ErrNotAProject) {
					t.Fatalf("got %v want %v", err, ErrNotAProject)
				}
			},
		},
		{
			name: "open refuses wrong application_id",
			run: func(t *testing.T, parent string) {
				dir := filepath.Join(parent, "foreign.provenencia")
				if err := os.MkdirAll(dir, 0o755); err != nil {
					t.Fatal(err)
				}
				db, err := openDB(catalogPath(dir))
				if err != nil {
					t.Fatal(err)
				}
				if _, err := db.Exec(`PRAGMA application_id = 1`); err != nil {
					db.Close()
					t.Fatal(err)
				}
				db.Close()
				_, err = Open(dir)
				if !errors.Is(err, ErrNotAProject) {
					t.Fatalf("got %v want %v", err, ErrNotAProject)
				}
			},
		},
		{
			name: "open refuses a catalog that is not sqlite",
			run: func(t *testing.T, parent string) {
				dir := filepath.Join(parent, "text.provenencia")
				if err := os.MkdirAll(dir, 0o755); err != nil {
					t.Fatal(err)
				}
				notSQLite := strings.Repeat("this is not a database.\n", 5)
				if err := os.WriteFile(catalogPath(dir), []byte(notSQLite), 0o644); err != nil {
					t.Fatal(err)
				}
				_, err := Open(dir)
				if !errors.Is(err, ErrNotAProject) {
					t.Fatalf("got %v want %v", err, ErrNotAProject)
				}
			},
		},
		{
			name: "open refuses unsupported user_version",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Future.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				dir := c.Dir()
				if _, err := c.db.Exec(`PRAGMA user_version = 99`); err != nil {
					c.Close()
					t.Fatal(err)
				}
				c.Close()
				_, err = Open(dir)
				if err == nil || !errors.Is(err, ErrUnsupportedVersion) {
					t.Fatalf("got %v want %v", err, ErrUnsupportedVersion)
				}
			},
		},
		{
			name: "create schema digest matches expected",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Hash.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				defer c.Close()
				got, err := schemaDigest(c.db)
				if err != nil {
					t.Fatal(err)
				}
				if got != expectedSchemaHash {
					t.Fatalf("schema digest %q want %q", got, expectedSchemaHash)
				}
			},
		},
		{
			name: "open refuses dropped table schema mismatch",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Drop.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				dir := c.Dir()
				if err := c.Close(); err != nil {
					t.Fatal(err)
				}
				db, err := openDB(catalogPath(dir))
				if err != nil {
					t.Fatal(err)
				}
				if _, err := db.Exec(`DROP TABLE sources`); err != nil {
					db.Close()
					t.Fatal(err)
				}
				db.Close()
				_, err = Open(dir)
				if !errors.Is(err, ErrSchemaMismatch) {
					t.Fatalf("got %v want %v", err, ErrSchemaMismatch)
				}
			},
		},
		{
			name: "open refuses rogue index schema mismatch",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Rogue.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				dir := c.Dir()
				if err := c.Close(); err != nil {
					t.Fatal(err)
				}
				db, err := openDB(catalogPath(dir))
				if err != nil {
					t.Fatal(err)
				}
				if _, err := db.Exec(`CREATE INDEX rogue_users_name ON users(display_name)`); err != nil {
					db.Close()
					t.Fatal(err)
				}
				db.Close()
				_, err = Open(dir)
				if !errors.Is(err, ErrSchemaMismatch) {
					t.Fatalf("got %v want %v", err, ErrSchemaMismatch)
				}
			},
		},
		{
			name: "create and reopen folder with query special chars",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Weird?Hash# Name.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				dir := c.Dir()
				if err := c.Close(); err != nil {
					t.Fatal(err)
				}
				c2, err := Open(dir)
				if err != nil {
					t.Fatal(err)
				}
				defer c2.Close()
				var n int
				if err := c2.db.QueryRow(`SELECT COUNT(*) FROM users`).Scan(&n); err != nil {
					t.Fatal(err)
				}
			},
		},
		{
			name: "second open fails then reopen after close",
			run: func(t *testing.T, parent string) {
				c, err := Create(parent, "Lock.provenencia")
				if err != nil {
					t.Fatal(err)
				}
				_, err = Open(c.Dir())
				if !errors.Is(err, ErrAlreadyOpen) {
					c.Close()
					t.Fatalf("got %v want %v", err, ErrAlreadyOpen)
				}
				if err := c.Close(); err != nil {
					t.Fatal(err)
				}
				c2, err := Open(c.Dir())
				if err != nil {
					t.Fatal(err)
				}
				c2.Close()
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			parent := t.TempDir()
			tt.run(t, parent)
		})
	}
}

func TestDSN(t *testing.T) {
	t.Setenv("PROVENENCIA_NO_SYNC", "")
	tests := []struct {
		name string
		path string
	}{
		{name: "question mark", path: "/tmp/foo?bar/provenencia.sqlite"},
		{name: "hash", path: "/tmp/foo#bar/provenencia.sqlite"},
		{name: "space", path: "/tmp/foo bar/provenencia.sqlite"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := dsn(tt.path)
			u, err := url.Parse(got)
			if err != nil {
				t.Fatal(err)
			}
			if u.Scheme != "file" {
				t.Fatalf("scheme %q", u.Scheme)
			}
			if u.Path != tt.path {
				t.Fatalf("path %q want %q", u.Path, tt.path)
			}
			q := u.Query()
			if q.Get("_busy_timeout") != "100" || q.Get("_foreign_keys") != "1" || q.Get("_journal_mode") != "WAL" || q.Get("_sync") != "FULL" {
				t.Fatalf("query %v", q)
			}
			cut := strings.Index(got, "?")
			if cut < 0 {
				t.Fatal("missing query")
			}
			if strings.Contains(got[:cut], "?") {
				t.Fatalf("unencoded ? in path %s", got)
			}
		})
	}
}

// A commit is on disk when COMMIT returns: a purge that unlinks a file after
// commit must not outlive a commit a power cut can roll back.
func TestCommitIsDurable(t *testing.T) {
	t.Setenv("PROVENENCIA_NO_SYNC", "")
	c, err := Create(t.TempDir(), "x.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	for pragma, want := range map[string]int{"synchronous": 2, "fullfsync": 1} {
		var got int
		if err := c.db.QueryRow(`PRAGMA ` + pragma).Scan(&got); err != nil {
			t.Fatal(err)
		}
		if got != want {
			t.Errorf("%s = %d, want %d", pragma, got, want)
		}
	}
}

// The test runs' switch turns sync off, so fixture commits do not wait on the drive.
func TestNoSync(t *testing.T) {
	t.Setenv("PROVENENCIA_NO_SYNC", "1")
	c, err := Create(t.TempDir(), "x.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	for pragma, want := range map[string]int{"synchronous": 0, "fullfsync": 0} {
		var got int
		if err := c.db.QueryRow(`PRAGMA ` + pragma).Scan(&got); err != nil {
			t.Fatal(err)
		}
		if got != want {
			t.Errorf("%s = %d, want %d", pragma, got, want)
		}
	}
}

func TestRequireProject(t *testing.T) {
	parent := t.TempDir()
	c, err := Create(parent, "P.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	dir := c.Dir()
	_ = c.Close()
	file := filepath.Join(parent, "plain.txt")
	if err := os.WriteFile(file, []byte("x"), 0o644); err != nil {
		t.Fatal(err)
	}
	tests := []struct {
		name string
		dir  string
		want error
	}{
		{"a project", dir, nil},
		{"a folder with no catalog", t.TempDir(), ErrNotAProject},
		{"a file", file, ErrNotAProject},
		{"a missing folder", filepath.Join(parent, "gone"), fs.ErrNotExist},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			err := RequireProject(tt.dir)
			if tt.want == nil && err != nil || tt.want != nil && !errors.Is(err, tt.want) {
				t.Fatalf("err = %v, want %v", err, tt.want)
			}
			if _, openErr := Open(tt.dir); tt.want != nil && !errors.Is(openErr, tt.want) {
				t.Fatalf("Open err = %v, want %v", openErr, tt.want)
			}
		})
	}
	if _, err := os.Stat(filepath.Join(parent, "gone")); err == nil {
		t.Fatal("RequireProject created the folder")
	}
}

func TestBeginWriteRefusesReads(t *testing.T) {
	closes := []struct {
		name  string
		close func(tx *Tx)
	}{
		{"Commit", func(tx *Tx) { _ = tx.Commit() }},
		{"Rollback", func(tx *Tx) { _ = tx.Rollback() }},
		{"Commit then Rollback", func(tx *Tx) { _ = tx.Commit(); _ = tx.Rollback() }},
	}
	for _, tt := range closes {
		t.Run(tt.name, func(t *testing.T) {
			c, err := Create(t.TempDir(), "t.provenencia")
			if err != nil {
				t.Fatal(err)
			}
			t.Cleanup(func() { _ = c.Close() })
			tx, err := c.BeginWrite()
			if err != nil {
				t.Fatal(err)
			}
			if _, err := c.DB(); !errors.Is(err, ErrReadInWrite) {
				t.Fatalf("open: %v", err)
			}
			tt.close(tx)
			db, err := c.DB()
			if err != nil {
				t.Fatalf("closed: %v", err)
			}
			var n int
			if err := db.QueryRow("SELECT 1").Scan(&n); err != nil {
				t.Fatal(err)
			}
			c.EndWrite()
		})
	}
}

// A graph read after Close returns an error: the graph's querier holds the
// handle it was attached with, and Close does not turn the read into a panic.
func TestGraphReadAfterClose(t *testing.T) {
	c, err := Create(t.TempDir(), "x.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	g := c.Graph()
	g.Drop()
	if err := c.Close(); err != nil {
		t.Fatal(err)
	}
	if _, err := g.Vocabulary(); err == nil {
		t.Fatal("Vocabulary after Close returned nil error")
	}
}
