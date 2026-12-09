package effects_test

import (
	"testing"

	"github.com/google/uuid"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// TestDerivativeSearch checks that a new derivative link, which is not
// audited, still names the search documents of every Source whose Artifacts
// hold its source File, and nothing else.
func TestDerivativeSearch(t *testing.T) {
	userID := []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	ur, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Tester", ur); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "census", Origin: vocabkey.OriginUser, Label: "Census"})
	if err != nil {
		t.Fatal(err)
	}
	var sourceIDs [][]byte
	for _, title := range []string{"A", "B", "C"} {
		s, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID},
			func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: title})
			})
		if err != nil {
			t.Fatal(err)
		}
		sourceIDs = append(sourceIDs, s.ID)
	}

	tx, err := c.BeginWrite()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(c.EndWrite)
	t.Cleanup(func() { _ = tx.Rollback() })

	newFile := func(checksum string) []byte {
		id, err := files.NewID()
		if err != nil {
			t.Fatal(err)
		}
		if err := files.Insert(tx.Tx, files.File{ID: id, ChecksumSHA256: checksum, MediaType: "image/png", ByteSize: 1}); err != nil {
			t.Fatal(err)
		}
		return id
	}
	source := newFile("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
	derived := newFile("bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb")
	for _, sourceID := range sourceIDs[:2] { // A and B hold the File; C does not
		if _, _, err := artifacts.Create(tx, userID, artifacts.CreateInput{SourceID: sourceID, FileID: source, Label: "Scan"}); err != nil {
			t.Fatal(err)
		}
	}

	linkID, err := uuid.NewV7()
	if err != nil {
		t.Fatal(err)
	}
	sourceUUID, _ := uuid.FromBytes(source)
	derivedUUID, _ := uuid.FromBytes(derived)
	change := rowchange.Created("file_derivative", linkID[:], map[string]any{
		"id":              linkID.String(),
		"source_file_id":  sourceUUID.String(),
		"derived_file_id": derivedUUID.String(),
		"derivative_type": "thumbnail",
	})
	set, err := effects.Resolve(tx.Tx, []rowchange.Change{change})
	if err != nil {
		t.Fatal(err)
	}
	if len(set.Search) != 1 || set.Search[0].Kind != catalogmodel.KindSource {
		t.Fatalf("search %+v, want one KindSource entry", set.Search)
	}
	got := set.Search[0].IDs
	if len(got) != 2 || !database.ContainsBlobID(got, sourceIDs[0]) || !database.ContainsBlobID(got, sourceIDs[1]) {
		t.Fatalf("source docs %x, want Sources A and B", got)
	}
	set.Search = nil
	if len(set.EvidenceGraphs)+len(set.SourceScopes)+len(set.Handles)+len(set.HandleScopes)+len(set.Reads)+len(set.Lists)+len(set.Deleted) != 0 || set.Structure {
		t.Fatalf("set %+v, want only Search", set)
	}
}

// TestMarkedChangeIsUnaudited checks that a change marked Unaudited is not
// recorded, is dropped from the audited list, and resolves to nothing.
func TestMarkedChangeIsUnaudited(t *testing.T) {
	id := []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}
	marked := rowchange.Unaudited(rowchange.Created("file", id, map[string]any{"id": "x"}))
	plain := *rowchange.Updated("source", id, map[string]any{"title": "a"}, map[string]any{"title": "b"})

	for _, tc := range []struct {
		ch   rowchange.Change
		want bool
	}{{marked, false}, {plain, true}} {
		got, err := effects.Recorded(tc.ch)
		if err != nil || got != tc.want {
			t.Fatalf("Recorded(%s) = %v, %v; want %v", tc.ch.EntityType, got, err, tc.want)
		}
	}
	kept, err := effects.WithoutUnaudited([]rowchange.Change{marked, plain})
	if err != nil {
		t.Fatal(err)
	}
	if len(kept) != 1 || kept[0].EntityType != "source" {
		t.Fatalf("WithoutUnaudited kept %+v, want the source change only", kept)
	}

	// A File an Artifact holds resolves its Source; the same change marked
	// Unaudited resolves nothing.
	userID := []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	ur, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Tester", ur); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "census", Origin: vocabkey.OriginUser, Label: "Census"})
	if err != nil {
		t.Fatal(err)
	}
	tx, err := c.BeginWrite()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(c.EndWrite)
	t.Cleanup(func() { _ = tx.Rollback() })
	src, _, err := sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "A"})
	if err != nil {
		t.Fatal(err)
	}
	fileID, err := files.NewID()
	if err != nil {
		t.Fatal(err)
	}
	if err := files.Insert(tx.Tx, files.File{ID: fileID, ChecksumSHA256: "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc", MediaType: "image/png", ByteSize: 1}); err != nil {
		t.Fatal(err)
	}
	if _, _, err := artifacts.Create(tx, userID, artifacts.CreateInput{SourceID: src.ID, FileID: fileID, Label: "Scan"}); err != nil {
		t.Fatal(err)
	}
	fileUUID, _ := uuid.FromBytes(fileID)
	fields := map[string]any{"id": fileUUID.String()}
	plainSet, err := effects.Resolve(tx.Tx, []rowchange.Change{rowchange.Deleted("file", fileID, fields)})
	if err != nil {
		t.Fatal(err)
	}
	if len(plainSet.Search) != 1 || len(plainSet.SourceScopes) == 0 {
		t.Fatalf("unmarked set %+v, want the Source's search document and scope", plainSet)
	}
	deleted := rowchange.Unaudited(rowchange.Deleted("file", fileID, fields))
	set, err := effects.Resolve(tx.Tx, []rowchange.Change{deleted})
	if err != nil {
		t.Fatal(err)
	}
	if len(set.Search)+len(set.SourceScopes)+len(set.Deleted)+len(set.Reads)+len(set.Lists) != 0 {
		t.Fatalf("set %+v, want nothing for a marked change", set)
	}

	if table, audited, err := effects.AuditedTable("file"); err != nil || table != "files" || !audited {
		t.Fatalf("AuditedTable(file) = %q, %v, %v", table, audited, err)
	}
	if _, audited, err := effects.AuditedTable("subject_position"); err != nil || audited {
		t.Fatalf("AuditedTable(subject_position) audited = %v, err %v; want false", audited, err)
	}
	if _, _, err := effects.AuditedTable("no_such_entity"); err == nil {
		t.Fatal("AuditedTable of an unknown entity: want an error")
	}
}
