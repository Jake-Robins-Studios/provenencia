package handlers

import (
	"errors"
	"strings"
	"sync"
	"sync/atomic"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/onboarding"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"github.com/google/uuid"
	"google.golang.org/protobuf/proto"
)

func TestConcurrentCatalogRPCs(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })

	created, err := onboarding.Complete(t.TempDir(), t.TempDir(), "Jake", "Concurrent")
	if err != nil {
		t.Fatal(err)
	}
	dir := created.ProjectDir
	listIn := marshalProto(t, &engine.ListSourcesRequest{ProjectDir: dir})
	countsIn := marshalProto(t, &engine.GetWorkspaceNavCountsRequest{ProjectDir: dir})

	var wg sync.WaitGroup
	var fails atomic.Int32
	for i := 0; i < 12; i++ {
		wg.Add(2)
		go func() {
			defer wg.Done()
			if _, err := ListSources(listIn); err != nil {
				fails.Add(1)
				t.Errorf("ListSources: %v", err)
			}
		}()
		go func() {
			defer wg.Done()
			if _, err := GetWorkspaceNavCounts(countsIn); err != nil {
				fails.Add(1)
				t.Errorf("GetWorkspaceNavCounts: %v", err)
			}
		}()
	}
	wg.Wait()
	if fails.Load() != 0 {
		t.Fatalf("%d concurrent RPCs failed", fails.Load())
	}

	// Session still held and reusable.
	out, err := ListSources(listIn)
	if err != nil {
		t.Fatal(err)
	}
	var resp engine.ListSourcesResponse
	if err := proto.Unmarshal(out, &resp); err != nil {
		t.Fatal(err)
	}
}

// auditedWrite commits one audited row (a Source type) and returns its revision.
func auditedWrite(t *testing.T, c *database.Catalog) int64 {
	t.Helper()
	res, err := writes.RunChanges(c, writes.Op{Action: "test"}, func(tx *database.Tx) ([]rowchange.Change, error) {
		_, changes, err := sourcetypes.UpsertTx(tx, sourcetypes.Type{
			Key: "t-" + database.UUIDString(uuidV7(t)), Origin: vocabkey.OriginProvenencia, Label: "Book",
		}, nil)
		return changes, err
	})
	if err != nil {
		t.Fatal(err)
	}
	if res.Revision == 0 {
		t.Fatal("the write recorded no revision")
	}
	return res.Revision
}

// unauditedWrite commits one unaudited row (a derivative link between two
// Files), the commit a thumbnail batch makes.
func unauditedWrite(t *testing.T, c *database.Catalog) {
	t.Helper()
	srcID, derivedID, linkID := uuidV7(t), uuidV7(t), uuidV7(t)
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(
		`INSERT INTO files (id, checksum_sha256, media_type, byte_size) VALUES (?, ?, 'image/png', 1), (?, ?, 'image/jpeg', 2)`,
		srcID, strings.Repeat("a", 64), derivedID, strings.Repeat("b", 64),
	); err != nil {
		t.Fatal(err)
	}
	res, err := writes.RunChanges(c, writes.Op{}, func(tx *database.Tx) ([]rowchange.Change, error) {
		if _, err := tx.Exec(
			`INSERT INTO file_derivatives (id, source_file_id, derived_file_id, derivative_type) VALUES (?, ?, ?, 'thumbnail')`,
			linkID, srcID, derivedID,
		); err != nil {
			return nil, err
		}
		return []rowchange.Change{{
			EntityType: "file_derivative",
			EntityID:   linkID,
			Action:     rowchange.ActionCreate,
			Fields:     map[string]rowchange.FieldDiff{"id": {Old: nil, New: database.UUIDString(linkID)}},
		}}, nil
	})
	if err != nil || res.Revision != 0 {
		t.Fatalf("unaudited write: rev %d, err %v", res.Revision, err)
	}
}

func uuidV7(t *testing.T) []byte {
	t.Helper()
	id, err := uuid.NewV7()
	if err != nil {
		t.Fatal(err)
	}
	return id[:]
}

func TestWithProjectCatalogAfterCommit(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	created, err := onboarding.Complete(t.TempDir(), t.TempDir(), "Jake", "AfterCommit")
	if err != nil {
		t.Fatal(err)
	}
	dir := created.ProjectDir
	faulted := errors.New("fault")
	t.Cleanup(func() { afterCommitFault = nil })

	var rev int64
	tests := []struct {
		name      string
		fault     bool
		panics    bool // the seam panics instead of returning an error
		fn        func(t *testing.T, c *database.Catalog) error
		wantSaved bool
		want      error // the exact error when not saved; nil means success
		wantCode  string
	}{
		{
			name: "a coded error after an audited commit",
			fn: func(t *testing.T, c *database.Catalog) error {
				rev = auditedWrite(t, c)
				return sources.ErrNotFound
			},
			wantSaved: true,
			wantCode:  apperr.CodeWritesSavedNotRead,
		},
		{
			name: "a verify mismatch after an audited commit",
			fn: func(t *testing.T, c *database.Catalog) error {
				auditedWrite(t, c)
				return graphcache.ErrVerify
			},
			want: graphcache.ErrVerify,
		},
		{
			name: "a failure before any write",
			fn:   func(*testing.T, *database.Catalog) error { return faulted },
			want: faulted,
		},
		{
			name: "an unaudited commit, then a refusal",
			fn: func(t *testing.T, c *database.Catalog) error {
				unauditedWrite(t, c)
				return sources.ErrNotFound
			},
			want: sources.ErrNotFound,
		},
		{
			name: "success",
			fn: func(t *testing.T, c *database.Catalog) error {
				auditedWrite(t, c)
				return nil
			},
		},
		{
			name: "a second call after a faulted one, with no write",
			fn:   func(*testing.T, *database.Catalog) error { return nil },
		},
		{
			name:  "the seam with no audited commit",
			fault: true,
			fn:    func(*testing.T, *database.Catalog) error { return nil },
		},
		{
			name:  "the seam after an audited commit",
			fault: true,
			fn: func(t *testing.T, c *database.Catalog) error {
				rev = auditedWrite(t, c)
				return nil
			},
			wantSaved: true,
			wantCode:  apperr.CodeWritesSavedNotRead,
		},
		{
			name:   "a panic in the reply read after an audited commit",
			panics: true,
			fn: func(t *testing.T, c *database.Catalog) error {
				rev = auditedWrite(t, c)
				return nil
			},
			wantSaved: true,
			wantCode:  apperr.CodeWritesSavedNotRead,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			afterCommitFault = nil
			if tt.fault {
				afterCommitFault = func() error { return faulted }
			}
			if tt.panics {
				afterCommitFault = func() error { panic("fault") }
			}
			err := withProjectCatalog(dir, func(c *database.Catalog) error { return tt.fn(t, c) })
			var saved *SavedNotReadError
			if tt.wantSaved {
				if !errors.As(err, &saved) {
					t.Fatalf("err = %v, want *SavedNotReadError", err)
				}
				if got := apperr.From(err).Code(); got != tt.wantCode {
					t.Fatalf("code = %q, want %q", got, tt.wantCode)
				}
				if saved.Effects.GetRevision() != rev {
					t.Fatalf("effects revision = %d, want %d", saved.Effects.GetRevision(), rev)
				}
				return
			}
			if errors.As(err, &saved) {
				t.Fatalf("err = %v, want no SavedNotReadError", err)
			}
			if !errors.Is(err, tt.want) {
				t.Fatalf("err = %v, want %v", err, tt.want)
			}
		})
	}
}

// A panic after an audited commit is a saved write, and the session reopens for the next call.
// A panic with no audited commit goes on as a panic.
func TestWithProjectCatalogPanic(t *testing.T) {
	t.Cleanup(func() { _ = catalogsession.CloseAll() })
	created, err := onboarding.Complete(t.TempDir(), t.TempDir(), "Jake", "Panic")
	if err != nil {
		t.Fatal(err)
	}
	dir := created.ProjectDir

	func() {
		defer func() {
			if r := recover(); r != "boom" {
				t.Fatalf("recover = %v, want the panic to go on", r)
			}
		}()
		_ = withProjectCatalog(dir, func(*database.Catalog) error { panic("boom") })
	}()

	var rev int64
	err = withProjectCatalog(dir, func(c *database.Catalog) error {
		rev = auditedWrite(t, c)
		panic("boom")
	})
	var saved *SavedNotReadError
	if !errors.As(err, &saved) || saved.Effects.GetRevision() != rev {
		t.Fatalf("err = %v, want *SavedNotReadError at revision %d", err, rev)
	}
	if err := withProjectCatalog(dir, func(*database.Catalog) error { return nil }); err != nil {
		t.Fatalf("next call: %v", err)
	}
}
