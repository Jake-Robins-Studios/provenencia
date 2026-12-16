package sourcemetadata

import (
	"bytes"
	"encoding/json"
	"errors"
	"math/rand"
	"os"
	"reflect"
	"slices"
	"sort"
	"strconv"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations/citationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/databasetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields/metadatafieldstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcevocab"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcevocab/sourcevocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sqlbatch"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/perftest"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/slug"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"github.com/google/uuid"
)

func TestSourceMetadata(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}

	latestAction := func(t *testing.T, c *database.Catalog) string {
		t.Helper()
		db, err := c.DB()
		if err != nil {
			t.Fatal(err)
		}
		var actionType string
		if err := db.QueryRow(`SELECT action_type FROM audit_transactions ORDER BY revision DESC LIMIT 1`).Scan(&actionType); err != nil {
			t.Fatal(err)
		}
		return actionType
	}
	workspaceKeys := func(t *testing.T, c *database.Catalog, sourceID []byte) []string {
		t.Helper()
		ws, err := ListWorkspace(c, sourceOwner(sourceID))
		if err != nil {
			t.Fatal(err)
		}
		keys := make([]string, 0, len(ws))
		for _, e := range ws {
			keys = append(keys, e.Field.Key)
		}
		return keys
	}
	hasKey := func(keys []string, key string) bool {
		for _, k := range keys {
			if k == key {
				return true
			}
		}
		return false
	}
	layoutOf := func(t *testing.T, c *database.Catalog, sourceID, fieldID []byte) (int, int) {
		t.Helper()
		db, err := c.DB()
		if err != nil {
			t.Fatal(err)
		}
		var sortOrder, dismissed int
		if err := db.QueryRow(
			`SELECT sort_order, dismissed FROM source_metadata_layout WHERE source_id = ? AND field_id = ?`,
			sourceID, fieldID,
		).Scan(&sortOrder, &dismissed); err != nil {
			t.Fatal(err)
		}
		return sortOrder, dismissed
	}

	tests := []struct {
		name string
		run  func(t *testing.T, c *database.Catalog)
	}{
		{
			name: "source_metadata has no date_value_id",
			run: func(t *testing.T, c *database.Catalog) {
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				rows, err := db.Query(`PRAGMA table_info(source_metadata)`)
				if err != nil {
					t.Fatal(err)
				}
				defer rows.Close()
				for rows.Next() {
					var cid int
					var name, typ string
					var notnull, pk int
					var dflt any
					if err := rows.Scan(&cid, &name, &typ, &notnull, &dflt, &pk); err != nil {
						t.Fatal(err)
					}
					if name == "date_value_id" {
						t.Fatal("date_value_id still on source_metadata")
					}
				}
			},
		},
		{
			name: "set text metadata",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				row, err := runSet(c, userID, src.ID, Input{
					FieldID: doc.ID, ValueText: "12345",
				})
				if err != nil {
					t.Fatal(err)
				}
				if row.ValueText != "12345" {
					t.Fatalf("%+v", row)
				}
				if latestAction(t, c) != "update_metadata" {
					t.Fatalf("action %q", latestAction(t, c))
				}
			},
		},
		{
			name: "set url and reject date on url field",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				field, err := runFieldCreate(c, "Landing page", metadatafields.DataTypeURL, "")
				if err != nil {
					t.Fatal(err)
				}
				row, err := runSet(c, userID, src.ID, Input{
					FieldID: field.ID, ValueText: "https://example.com/record",
				})
				if err != nil {
					t.Fatal(err)
				}
				if row.ValueText != "https://example.com/record" {
					t.Fatalf("%+v", row)
				}
				if _, err := runSet(c, userID, src.ID, Input{
					FieldID: field.ID, ValueText: "www.url.com",
				}); err != nil {
					t.Fatal(err)
				}
				folded, err := runSet(c, userID, src.ID, Input{
					FieldID: field.ID, ValueText: "HTTPS://Example.COM/Record",
				})
				if err != nil {
					t.Fatal(err)
				}
				if folded.ValueText != "https://example.com/Record" {
					t.Fatalf("canonical %q", folded.ValueText)
				}
				if _, err := runSet(c, userID, src.ID, Input{
					FieldID: field.ID, ValueText: "file:/tmp",
				}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("file url %v", err)
				}
				if _, err := runSet(c, userID, src.ID, Input{
					FieldID: field.ID, ValueText: "not a url",
				}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("junk url %v", err)
				}
			},
		},
		{
			name: "date-named fields are text",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				rec := seededField(t, c, "record_date")
				if rec.DataType != metadatafields.DataTypeText {
					t.Fatalf("record_date type %q", rec.DataType)
				}
				row, err := runSet(c, userID, src.ID, Input{
					FieldID: rec.ID, ValueText: "about the year 1890",
				})
				if err != nil {
					t.Fatal(err)
				}
				if row.ValueText != "about the year 1890" {
					t.Fatalf("%+v", row)
				}
				kept, err := runSet(c, userID, src.ID, Input{
					FieldID:   rec.ID,
					ValueText: "circa 1890",
				})
				if err != nil {
					t.Fatal(err)
				}
				if kept.ValueText != "circa 1890" {
					t.Fatalf("%+v", kept)
				}
			},
		},
		{
			name: "clear and upsert same pair",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				first, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "111"})
				if err != nil {
					t.Fatal(err)
				}
				second, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "222"})
				if err != nil {
					t.Fatal(err)
				}
				if string(first.ID) != string(second.ID) || second.ValueText != "222" {
					t.Fatalf("first=%+v second=%+v", first, second)
				}
				list := values(t, c, src.ID)
				if len(list) != 1 {
					t.Fatalf("len=%d", len(list))
				}
				if err := runClear(c, userID, src.ID, doc.ID); err != nil {
					t.Fatal(err)
				}
				if latestAction(t, c) != "update_metadata" {
					t.Fatalf("action %q", latestAction(t, c))
				}
				list = values(t, c, src.ID)
				if len(list) != 0 {
					t.Fatalf("after clear len=%d", len(list))
				}
				if err := runClear(c, userID, src.ID, doc.ID); err != nil {
					t.Fatal(err)
				}
			},
		},
		{
			name: "list workspace suggested and extras",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "12345"}); err != nil {
					t.Fatal(err)
				}
				extraID, err := metadatafieldstest.Upsert(c, metadatafields.Field{
					Key: "shelf_mark", Origin: vocabkey.OriginUser, Label: "Shelf mark", DataType: metadatafields.DataTypeText,
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, err := runSet(c, userID, src.ID, Input{FieldID: extraID, ValueText: "A-12"}); err != nil {
					t.Fatal(err)
				}
				ws, err := ListWorkspace(c, sourceOwner(src.ID))
				if err != nil {
					t.Fatal(err)
				}
				var sawDoc, sawUnsetSuggested, sawExtra bool
				for _, e := range ws {
					switch e.Field.Key {
					case "document_number":
						sawDoc = true
						if !e.Suggested || e.Value == nil || e.Value.ValueText != "12345" {
							t.Fatalf("document_number %+v", e)
						}
					case "record_date", "issue_date":
						if e.Suggested && e.Value == nil {
							sawUnsetSuggested = true
						}
					case "shelf_mark":
						sawExtra = true
						if e.Suggested || e.Value == nil || e.Value.ValueText != "A-12" {
							t.Fatalf("extra %+v", e)
						}
					}
				}
				if !sawDoc || !sawUnsetSuggested || !sawExtra {
					t.Fatalf("doc=%v unset=%v extra=%v entries=%d", sawDoc, sawUnsetSuggested, sawExtra, len(ws))
				}
			},
		},
		{
			name: "list workspace suggests the type's one list",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				fieldID, err := metadatafieldstest.Upsert(c, metadatafields.Field{
					Key: "shelf_mark", Origin: vocabkey.OriginUser, Label: "Shelf mark", DataType: metadatafields.DataTypeText,
				})
				if err != nil {
					t.Fatal(err)
				}
				if err := sourcevocabtest.Append(c, src.SourceTypeID, fieldID); err != nil {
					t.Fatal(err)
				}
				ws, err := ListWorkspace(c, sourceOwner(src.ID))
				if err != nil {
					t.Fatal(err)
				}
				suggested := 0
				sawShelf := false
				for _, e := range ws {
					if e.Field.Key == "shelf_mark" {
						sawShelf = e.Suggested
					}
					if e.Suggested {
						suggested++
					}
				}
				want, err := sourcevocab.ListSuggestions(c, src.SourceTypeID)
				if err != nil {
					t.Fatal(err)
				}
				if !sawShelf || suggested != len(want) {
					t.Fatalf("shelf_mark suggested = %v, suggested = %d, want the type's %d", sawShelf, suggested, len(want))
				}
			},
		},
		{
			name: "source delete cascades metadata",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "x"}); err != nil {
					t.Fatal(err)
				}
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				if _, err := db.Exec(`DELETE FROM sources WHERE id = ?`, src.ID); err != nil {
					t.Fatal(err)
				}
				if countRows(t, c, "source_metadata") != 0 {
					t.Fatalf("count %d", countRows(t, c, "source_metadata"))
				}
			},
		},
		{
			name: "layout table shipped with catalog format",
			run: func(t *testing.T, c *database.Catalog) {
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				var ver int
				if err := db.QueryRow(`PRAGMA user_version`).Scan(&ver); err != nil {
					t.Fatal(err)
				}
				if ver < 13 {
					t.Fatalf("user_version %d want >= 13", ver)
				}
				rows, err := db.Query(`PRAGMA table_info(source_metadata_layout)`)
				if err != nil {
					t.Fatal(err)
				}
				defer rows.Close()
				got := map[string]struct{}{}
				for rows.Next() {
					var cid int
					var name, colType string
					var notNull int
					var dflt any
					var pk int
					if err := rows.Scan(&cid, &name, &colType, &notNull, &dflt, &pk); err != nil {
						t.Fatal(err)
					}
					got[name] = struct{}{}
				}
				if err := rows.Err(); err != nil {
					t.Fatal(err)
				}
				for _, want := range []string{"source_id", "field_id", "sort_order", "dismissed"} {
					if _, ok := got[want]; !ok {
						t.Fatalf("column %q missing, got %v", want, got)
					}
				}
			},
		},
		{
			name: "dismiss hides empty suggestion and persists",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				issue := seededField(t, c, "issue_date")
				if err := runDismissSuggestion(c, userID, src.ID, issue.ID); err != nil {
					t.Fatal(err)
				}
				if latestAction(t, c) != "dismiss_metadata_suggestion" {
					t.Fatalf("action %q", latestAction(t, c))
				}
				if _, dismissed := layoutOf(t, c, src.ID, issue.ID); dismissed != 1 {
					t.Fatalf("dismissed %d", dismissed)
				}
				keys := workspaceKeys(t, c, src.ID)
				if hasKey(keys, "issue_date") || !hasKey(keys, "document_number") {
					t.Fatalf("keys %v", keys)
				}
				// Dismissing twice must stay a no-op rather than error.
				if err := runDismissSuggestion(c, userID, src.ID, issue.ID); err != nil {
					t.Fatal(err)
				}
				if keys := workspaceKeys(t, c, src.ID); hasKey(keys, "issue_date") {
					t.Fatalf("re-dismiss keys %v", keys)
				}
			},
		},
		{
			name: "dismiss with existing value keeps the value visible",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "12345"}); err != nil {
					t.Fatal(err)
				}
				if err := runDismissSuggestion(c, userID, src.ID, doc.ID); err != nil {
					t.Fatal(err)
				}
				if latestAction(t, c) != "update_metadata" {
					t.Fatalf("dismiss audited a value field: %q", latestAction(t, c))
				}
				if _, dismissed := layoutOf(t, c, src.ID, doc.ID); dismissed != 0 {
					t.Fatalf("dismissed %d", dismissed)
				}
				keys := workspaceKeys(t, c, src.ID)
				if !hasKey(keys, "document_number") {
					t.Fatalf("keys %v", keys)
				}
			},
		},
		{
			name: "reorder rewrites workspace order and keeps dismissals",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				rec := seededField(t, c, "record_date")
				issue := seededField(t, c, "issue_date")
				if err := runDismissSuggestion(c, userID, src.ID, issue.ID); err != nil {
					t.Fatal(err)
				}
				if err := runReorder(c, userID, src.ID, [][]byte{rec.ID, doc.ID, issue.ID}); err != nil {
					t.Fatal(err)
				}
				if latestAction(t, c) != "reorder_metadata" {
					t.Fatalf("action %q", latestAction(t, c))
				}
				keys := workspaceKeys(t, c, src.ID)
				if len(keys) != 2 || keys[0] != "record_date" || keys[1] != "document_number" {
					t.Fatalf("keys %v", keys)
				}
				if order, dismissed := layoutOf(t, c, src.ID, issue.ID); order != 2 || dismissed != 1 {
					t.Fatalf("issue_date layout order=%d dismissed=%d", order, dismissed)
				}
			},
		},
		{
			name: "set gives a new field a layout slot at the end",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				extraID, err := metadatafieldstest.Upsert(c, metadatafields.Field{
					Key: "shelf_mark", Origin: vocabkey.OriginUser, Label: "Shelf mark", DataType: metadatafields.DataTypeText,
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, err := runSet(c, userID, src.ID, Input{FieldID: extraID, ValueText: "A-12"}); err != nil {
					t.Fatal(err)
				}
				if order, dismissed := layoutOf(t, c, src.ID, extraID); order != 0 || dismissed != 0 {
					t.Fatalf("extra layout order=%d dismissed=%d", order, dismissed)
				}
				doc := seededField(t, c, "document_number")
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "12345"}); err != nil {
					t.Fatal(err)
				}
				if order, _ := layoutOf(t, c, src.ID, doc.ID); order != 1 {
					t.Fatalf("document_number order %d", order)
				}
				// Updating an existing value must not append a second slot.
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "999"}); err != nil {
					t.Fatal(err)
				}
				if order, _ := layoutOf(t, c, src.ID, doc.ID); order != 1 {
					t.Fatalf("document_number order after update %d", order)
				}
				keys := workspaceKeys(t, c, src.ID)
				want := []string{"shelf_mark", "document_number", "record_date", "issue_date"}
				if len(keys) != len(want) {
					t.Fatalf("keys %v want %v", keys, want)
				}
				for i := range want {
					if keys[i] != want[i] {
						t.Fatalf("keys %v want %v", keys, want)
					}
				}
			},
		},
		{
			name: "reject bad layout arguments",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				missing := make([]byte, 16)
				missing[15] = 9
				if err := runDismissSuggestion(c, userID, missing, doc.ID); !errors.Is(err, ErrInvalid) {
					t.Fatalf("bad source %v", err)
				}
				if err := runDismissSuggestion(c, userID, src.ID, missing); !errors.Is(err, ErrInvalid) {
					t.Fatalf("bad field %v", err)
				}
				if err := runDismissSuggestion(c, nil, src.ID, doc.ID); !errors.Is(err, ErrInvalid) {
					t.Fatalf("nil user %v", err)
				}
				if err := runReorder(c, userID, src.ID, nil); !errors.Is(err, ErrInvalid) {
					t.Fatalf("empty list %v", err)
				}
				if err := runReorder(c, userID, src.ID, [][]byte{doc.ID, doc.ID}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("duplicate field %v", err)
				}
				if err := runReorder(c, userID, src.ID, [][]byte{missing}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("missing field %v", err)
				}
				if err := runReorder(c, userID, missing, [][]byte{doc.ID}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("bad source %v", err)
				}
				if err := runReorder(c, userID, src.ID, [][]byte{{1, 2, 3}}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("short field id %v", err)
				}
			},
		},
		{
			name: "source delete cascades layout",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "x"}); err != nil {
					t.Fatal(err)
				}
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				if _, err := db.Exec(`DELETE FROM sources WHERE id = ?`, src.ID); err != nil {
					t.Fatal(err)
				}
				var n int
				if err := db.QueryRow(`SELECT COUNT(*) FROM source_metadata_layout`).Scan(&n); err != nil {
					t.Fatal(err)
				}
				if n != 0 {
					t.Fatalf("layout rows %d", n)
				}
			},
		},
		{
			name: "reject bad ids and empty text set",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				missing := make([]byte, 16)
				missing[15] = 9
				if _, err := runSet(c, userID, missing, Input{FieldID: doc.ID, ValueText: "x"}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("bad source %v", err)
				}
				if _, err := runSet(c, userID, src.ID, Input{FieldID: missing, ValueText: "x"}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("bad field %v", err)
				}
				if _, err := runSet(c, nil, src.ID, Input{FieldID: doc.ID, ValueText: "x"}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("nil user %v", err)
				}
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("empty text %v", err)
				}
				link, err := runFieldCreate(c, "Web page", metadatafields.DataTypeURL, "")
				if err != nil {
					t.Fatal(err)
				}
				_, err = runSet(c, userID, src.ID, Input{FieldID: link.ID, ValueText: "not a link"})
				if !errors.Is(err, ErrInvalid) || !reflect.DeepEqual(errParams(t, err), []string{database.UUIDString(link.ID)}) {
					t.Fatalf("bad url %v %v", err, errParams(t, err))
				}
				_, err = runSet(c, userID, src.ID, Input{FieldID: missing, ValueText: "x"})
				if !errors.Is(err, ErrInvalid) || len(errParams(t, err)) != 0 {
					t.Fatalf("missing field %v", err)
				}
			},
		},
		{
			name: "list workspace reads several extras",
			run: func(t *testing.T, c *database.Catalog) {
				src := birthOfAlice(t, c, userID)
				doc := seededField(t, c, "document_number")
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "12345"}); err != nil {
					t.Fatal(err)
				}
				for _, label := range []string{"a", "b", "c"} {
					f, err := runFieldCreate(c, label, metadatafields.DataTypeText, "")
					if err != nil {
						t.Fatal(err)
					}
					if _, err := runSet(c, userID, src.ID, Input{FieldID: f.ID, ValueText: "v-" + label}); err != nil {
						t.Fatal(err)
					}
				}
				// Layout holds every filled field in the order it was filled; drop it
				// so the list shows suggestions in type order, then extras by field id.
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				if _, err := db.Exec(`DELETE FROM source_metadata_layout`); err != nil {
					t.Fatal(err)
				}
				ws, err := ListWorkspace(c, sourceOwner(src.ID))
				if err != nil {
					t.Fatal(err)
				}
				var suggested, extras []string
				for _, e := range ws {
					if e.Suggested {
						suggested = append(suggested, e.Field.Key)
						continue
					}
					if e.Value == nil || e.Value.ValueText != "v-"+e.Field.Key || e.Field.Label != e.Field.Key {
						t.Fatalf("extra %+v", e)
					}
					extras = append(extras, e.Field.Key)
				}
				if len(suggested) == 0 || !slices.Contains(suggested, "document_number") {
					t.Fatalf("suggested %v", suggested)
				}
				if !slices.Equal(extras, []string{"a", "b", "c"}) {
					t.Fatalf("extras %v", extras)
				}
				list, err := sourcevocab.ListSuggestions(c, src.SourceTypeID)
				if err != nil {
					t.Fatal(err)
				}
				want := make([]string, 0, len(list)+3)
				for _, s := range list {
					want = append(want, s.Field.Key)
				}
				want = append(want, "a", "b", "c")
				if got := workspaceKeys(t, c, src.ID); !slices.Equal(got, want) {
					t.Fatalf("keys %v, want the type's suggestions then extras %v", got, want)
				}
			},
		},
		{
			name: "list workspace on a missing source is invalid",
			run: func(t *testing.T, c *database.Catalog) {
				birthOfAlice(t, c, userID)
				missing := make([]byte, 16)
				missing[15] = 9
				if _, err := ListWorkspace(c, sourceOwner(missing)); !errors.Is(err, ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c, _ := testWorld(t)
			tt.run(t, c)
		})
	}
}

func sourceOwner(id []byte) Owner { return Owner{Level: vocabkey.LevelSource, ID: id} }

// values reads the owner's stored value rows in a read transaction.
func values(t *testing.T, c *database.Catalog, sourceID []byte) []Row {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	rows, err := listByOwners(tx, []Owner{sourceOwner(sourceID)})
	if err != nil {
		t.Fatal(err)
	}
	return rows
}

func runSet(c *database.Catalog, userID, sourceID []byte, in Input) (Row, error) {
	row, _, err := runSetOwner(c, userID, sourceOwner(sourceID), in)
	return row, err
}

func runClear(c *database.Catalog, userID, sourceID, fieldID []byte) error {
	_, err := runClearOwner(c, userID, sourceOwner(sourceID), fieldID)
	return err
}

// runSetOwner runs Set on any owner in its own transaction.
func runSetOwner(c *database.Catalog, userID []byte, owner Owner, in Input) (Row, []rowchange.Change, error) {
	var changes []rowchange.Change
	row, _, err := writes.Run(c, writes.Op{Action: "update_metadata", UserID: userID},
		func(tx *database.Tx) (Row, []rowchange.Change, error) {
			r, ch, err := Set(tx, userID, owner, in)
			changes = ch
			return r, ch, err
		})
	return row, changes, err
}

// runClearOwner runs Clear on any owner in its own transaction.
func runClearOwner(c *database.Catalog, userID []byte, owner Owner, fieldID []byte) ([]rowchange.Change, error) {
	var changes []rowchange.Change
	_, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			var err error
			changes, err = Clear(tx, userID, owner, fieldID)
			return changes, err
		})
	return changes, err
}

func runDismissSuggestion(c *database.Catalog, userID, sourceID, fieldID []byte) error {
	_, err := writes.RunChanges(c, writes.Op{Action: "dismiss_metadata_suggestion", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			return DismissSuggestion(tx, userID, sourceOwner(sourceID), fieldID)
		})
	return err
}

// runDismissOwner runs DismissSuggestion on any owner in its own transaction.
func runDismissOwner(c *database.Catalog, userID []byte, owner Owner, fieldID []byte) error {
	_, err := writes.RunChanges(c, writes.Op{Action: "dismiss_metadata_suggestion", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			return DismissSuggestion(tx, userID, owner, fieldID)
		})
	return err
}

func runReorder(c *database.Catalog, userID, sourceID []byte, fieldIDs [][]byte) error {
	_, err := writes.RunChanges(c, writes.Op{Action: "reorder_metadata", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			return Reorder(tx, userID, sourceOwner(sourceID), fieldIDs)
		})
	return err
}

func runFieldCreate(c *database.Catalog, label, dataType, description string) (metadatafields.Field, error) {
	got, _, err := writes.Run(c, writes.Op{Action: "create_metadata_field"},
		func(tx *database.Tx) (metadatafields.Field, []rowchange.Change, error) {
			return metadatafields.Create(tx, label, dataType, description, "")
		})
	return got, err
}

func runCreateAll(c *database.Catalog, userID, sourceID []byte, d Draft) ([]rowchange.Change, error) {
	var changes []rowchange.Change
	_, err := writes.RunChanges(c, writes.Op{Action: "copy_source", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			var err error
			changes, err = CreateAll(tx, userID, sourceOwner(sourceID), d)
			return changes, err
		})
	return changes, err
}

func TestWorkspaceEntryOpenHref(t *testing.T) {
	entry := func(dataType, value string) WorkspaceEntry {
		return WorkspaceEntry{
			Field: metadatafields.Field{DataType: dataType},
			Value: &Row{ValueText: value},
		}
	}
	tests := []struct {
		name  string
		entry WorkspaceEntry
		want  string
	}{
		{name: "url field, host-shaped value", entry: entry(metadatafields.DataTypeURL, "www.example.org"), want: "https://www.example.org"},
		{name: "url field, https value", entry: entry(metadatafields.DataTypeURL, "https://example.org/records"), want: "https://example.org/records"},
		{name: "url field, damaged file value", entry: entry(metadatafields.DataTypeURL, "file:///System/Applications/Calculator.app"), want: ""},
		{name: "url field, damaged smb value", entry: entry(metadatafields.DataTypeURL, "smb://server.example.org/share"), want: ""},
		{name: "text field, host-shaped value", entry: entry(metadatafields.DataTypeText, "www.example.org"), want: ""},
		{name: "url field, suggested and unset", entry: WorkspaceEntry{Field: metadatafields.Field{DataType: metadatafields.DataTypeURL}, Suggested: true}, want: ""},
		{name: "url field, no value of its own, inherited link", entry: WorkspaceEntry{Field: metadatafields.Field{DataType: metadatafields.DataTypeURL}, Inherited: &Row{ValueText: "https://example.org/calder"}}, want: ""},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := tt.entry.OpenHref(); got != tt.want {
				t.Fatalf("OpenHref() = %q, want %q", got, tt.want)
			}
		})
	}
	inherited := func(dataType, value string) WorkspaceEntry {
		return WorkspaceEntry{Field: metadatafields.Field{DataType: dataType}, Inherited: &Row{ValueText: value}}
	}
	t.Run("inherited", func(t *testing.T) {
		if got := inherited(metadatafields.DataTypeURL, "https://example.org/calder").InheritedOpenHref(); got != "https://example.org/calder" {
			t.Fatalf("InheritedOpenHref() = %q", got)
		}
		if got := inherited(metadatafields.DataTypeText, "www.example.org").InheritedOpenHref(); got != "" {
			t.Fatalf("a text field's InheritedOpenHref() = %q, want none", got)
		}
		if got := (WorkspaceEntry{Field: metadatafields.Field{DataType: metadatafields.DataTypeURL}}).InheritedOpenHref(); got != "" {
			t.Fatalf("nothing inherited: InheritedOpenHref() = %q, want none", got)
		}
	})
}

func TestCreateAll(t *testing.T) {
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}

	tests := []struct {
		name string
		run  func(t *testing.T)
	}{
		{
			name: "values with no layout rows write no layout",
			run: func(t *testing.T) {
				c, _, src, text, _, _, _ := applyWorld(t)
				changes, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: text.ID, ValueText: "No. 7"}}})
				if err != nil {
					t.Fatal(err)
				}
				if len(changes) != 1 || changes[0].EntityType != "source_metadata" {
					t.Fatalf("changes %+v", changes)
				}
				rows := values(t, c, src.ID)
				if len(rows) != 1 || rows[0].ValueText != "No. 7" {
					t.Fatalf("rows %+v", rows)
				}
				if n := countRows(t, c, "source_metadata_layout"); n != 0 {
					t.Fatalf("layout rows %d", n)
				}
			},
		},
		{
			name: "dismissed layout row on a valued field stays dismissed",
			run: func(t *testing.T) {
				c, _, src, text, link, _, _ := applyWorld(t)
				changes, err := runCreateAll(c, userID, src.ID, Draft{
					Values: []Input{{FieldID: text.ID, ValueText: "No. 7"}},
					Layout: []LayoutRow{{FieldID: link.ID, SortOrder: 0}, {FieldID: text.ID, SortOrder: 1, Dismissed: true}},
				})
				if err != nil {
					t.Fatal(err)
				}
				if len(changes) != 3 || changes[0].EntityType != "source_metadata" ||
					changes[1].EntityType != "source_metadata_layout" || changes[2].EntityType != "source_metadata_layout" {
					t.Fatalf("changes %+v", changes)
				}
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				var dismissed int
				if err := db.QueryRow(`SELECT dismissed FROM source_metadata_layout WHERE source_id = ? AND field_id = ?`, src.ID, text.ID).Scan(&dismissed); err != nil || dismissed != 1 {
					t.Fatalf("dismissed %d err %v", dismissed, err)
				}
				// A layout row for a field with no value is allowed.
				if n := countRows(t, c, "source_metadata_layout"); n != 2 {
					t.Fatalf("layout rows %d", n)
				}
			},
		},
		{
			name: "URL value takes the form Set stores",
			run: func(t *testing.T) {
				c, _, src, _, link, _, _ := applyWorld(t)
				if _, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: link.ID, ValueText: "HTTPS://Example.org/a"}}}); err != nil {
					t.Fatal(err)
				}
				rows := values(t, c, src.ID)
				if len(rows) != 1 {
					t.Fatalf("rows %+v", rows)
				}
				if rows[0].ValueText != "https://example.org/a" {
					t.Fatalf("stored %q", rows[0].ValueText)
				}
			},
		},
		{
			name: "source that already has a value is refused",
			run: func(t *testing.T) {
				c, _, src, text, link, _, _ := applyWorld(t)
				if _, err := runSet(c, userID, src.ID, Input{FieldID: text.ID, ValueText: "x"}); err != nil {
					t.Fatal(err)
				}
				_, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: link.ID, ValueText: "https://example.org"}}})
				if !errors.Is(err, ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
		{
			name: "source that already has a layout row is refused",
			run: func(t *testing.T) {
				c, _, src, text, link, _, _ := applyWorld(t)
				if err := runDismissSuggestion(c, userID, src.ID, text.ID); err != nil {
					t.Fatal(err)
				}
				_, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: link.ID, ValueText: "https://example.org"}}})
				if !errors.Is(err, ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
		{
			name: "unknown field and empty text are refused",
			run: func(t *testing.T) {
				c, _, src, text, _, _, _ := applyWorld(t)
				missing := make([]byte, 16)
				missing[15] = 9
				if _, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: missing, ValueText: "x"}}}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("value field: %v", err)
				}
				if _, err := runCreateAll(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: missing}}}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("layout field: %v", err)
				}
				if _, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: text.ID}}}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("empty text: %v", err)
				}
				if n := countRows(t, c, "source_metadata") + countRows(t, c, "source_metadata_layout"); n != 0 {
					t.Fatalf("rows %d", n)
				}
			},
		},
		{
			name: "empty inputs write nothing",
			run: func(t *testing.T) {
				c, _, src, _, _, _, _ := applyWorld(t)
				changes, err := runCreateAll(c, userID, src.ID, Draft{})
				if err != nil || len(changes) != 0 {
					t.Fatalf("changes %+v err %v", changes, err)
				}
			},
		},
		{
			name: "ReadDraftTx returns layout rows by sort order",
			run: func(t *testing.T) {
				c, _, src, text, link, _, _ := applyWorld(t)
				if _, err := runCreateAll(c, userID, src.ID, Draft{
					Layout: []LayoutRow{{FieldID: text.ID, SortOrder: 1}, {FieldID: link.ID, SortOrder: 0, Dismissed: true}},
				}); err != nil {
					t.Fatal(err)
				}
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				tx, err := db.Begin()
				if err != nil {
					t.Fatal(err)
				}
				defer tx.Rollback()
				d, err := ReadDraftTx(tx, sourceOwner(src.ID))
				if err != nil {
					t.Fatal(err)
				}
				got := d.Layout
				if len(got) != 2 || !bytes.Equal(got[0].FieldID, link.ID) || !got[0].Dismissed ||
					!bytes.Equal(got[1].FieldID, text.ID) || got[1].Dismissed {
					t.Fatalf("layout %+v", got)
				}
			},
		},
		{
			name: "CreateAll stores a supplied value",
			run: func(t *testing.T) {
				c, userID, src, text, _, _, _ := applyWorld(t)
				if _, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: text.ID, ValueText: "Topeka", Mark: valuemark.Mark{Supplied: true}}}}); err != nil {
					t.Fatal(err)
				}
				rows := values(t, c, src.ID)
				if len(rows) != 1 || rows[0].ValueText != "Topeka" || rows[0].Mark != (valuemark.Mark{Supplied: true}) {
					t.Fatalf("rows %+v", rows)
				}
			},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, tt.run)
	}
}

// seedBirthCertificate gives the catalog its own small vocabulary, not the
// product seed: a provenencia birth certificate type suggesting three Source
// fields, which these tests are about.
func seedBirthCertificate(t *testing.T, c *database.Catalog) {
	t.Helper()
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "birth_certificate", Origin: vocabkey.OriginProvenencia, Label: "Birth certificate", IconKey: "type_certificate",
	})
	if err != nil {
		t.Fatal(err)
	}
	for _, f := range []struct{ key, label string }{
		{"document_number", "Document number"},
		{"record_date", "Record date"},
		{"issue_date", "Issue date"},
	} {
		fieldID, err := metadatafieldstest.Upsert(c, metadatafields.Field{
			Key: f.key, Origin: vocabkey.OriginProvenencia, Label: f.label, DataType: metadatafields.DataTypeText,
		})
		if err != nil {
			t.Fatal(err)
		}
		if err := sourcevocabtest.Append(c, typeID, fieldID); err != nil {
			t.Fatal(err)
		}
	}
}

// testWorld is a catalog with a user and a Source of a birth certificate type.
func testWorld(t *testing.T) (c *database.Catalog, userID []byte) {
	t.Helper()
	c, userID = emptyWorld(t)
	seedBirthCertificate(t, c)
	return c, userID
}

// seededWorld is a catalog with a user and the product seed (sourcevocabtest.Install).
// It never calls seedBirthCertificate, whose format-less type the seed's would collide with.
func seededWorld(t testing.TB) (c *database.Catalog, userID []byte) {
	t.Helper()
	c, userID = emptyWorld(t)
	if err := sourcevocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	return c, userID
}

// emptyWorld is a catalog with a user and no vocabulary.
func emptyWorld(t testing.TB) (c *database.Catalog, userID []byte) {
	t.Helper()
	userID = []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { c.Close() })
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	return c, userID
}

func newSource(t testing.TB, c *database.Catalog, userID, typeID []byte, title string) sources.Source {
	t.Helper()
	s, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: title})
	})
	if err != nil {
		t.Fatal(err)
	}
	return s
}

// birthOfAlice is a Source of testWorld's birth certificate type.
func birthOfAlice(t *testing.T, c *database.Catalog, userID []byte) sources.Source {
	t.Helper()
	cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	return newSource(t, c, userID, cert.ID, "Birth of Alice")
}

func TestStoresAreRegistered(t *testing.T) {
	var want, got []string
	for _, l := range vocabkey.Levels() {
		want = append(want, string(l))
	}
	for l := range stores {
		got = append(got, string(l))
	}
	sort.Strings(want)
	sort.Strings(got)
	if !slices.Equal(got, want) {
		t.Fatalf("store levels = %v, want vocabkey.Levels %v", got, want)
	}
	for _, e := range catalogmodel.MetadataTables {
		st := stores[e.Level]
		if st == nil {
			t.Fatalf("no store for %q", e.Level)
		}
		if st.level != e.Level || st.ownerColumn != e.OwnerColumn || st.values != e.Values || st.layout != e.Layout {
			t.Fatalf("store %q = (%q, %q, %q, %q), want the entry's names", e.Level, st.level, st.ownerColumn, st.values, st.layout)
		}
	}
}

func TestSourcePathIn(t *testing.T) {
	tests := []struct {
		name  string
		list  []catalogmodel.MetadataLevelTables
		level vocabkey.Level
		want  string
	}{
		{"source", catalogmodel.MetadataTables, vocabkey.LevelSource,
			"SELECT t0.id, t0.source_type_id, t0.id FROM sources t0 WHERE t0.id IN ("},
		{"artifact", catalogmodel.MetadataTables, vocabkey.LevelArtifact,
			"SELECT t0.id, t1.source_type_id, t1.id, t0.source_id FROM artifacts t0 JOIN sources t1 ON t1.id = t0.source_id WHERE t0.id IN ("},
		{"graph", catalogmodel.MetadataTables, vocabkey.LevelGraph,
			"SELECT t0.id, t1.source_type_id, t1.id, t0.source_id FROM evidence_graphs t0 JOIN sources t1 ON t1.id = t0.source_id WHERE t0.id IN ("},
		{"citation", catalogmodel.MetadataTables, vocabkey.LevelCitation,
			"SELECT t0.id, t2.source_type_id, t2.id, t0.graph_id, t0.artifact_id FROM citations t0 JOIN artifacts t1 ON t1.id = t0.artifact_id JOIN sources t2 ON t2.id = t1.source_id WHERE t0.id IN ("},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			path, err := catalogmodel.SourcePath(tc.list, tc.level)
			if err != nil {
				t.Fatal(err)
			}
			if got := sourcePathIn(path); got != tc.want {
				t.Fatalf("got  %s\nwant %s", got, tc.want)
			}
		})
	}
}

func TestOwnerLevels(t *testing.T) {
	c, userID := testWorld(t)
	src := birthOfAlice(t, c, userID)
	doc := seededField(t, c, "document_number")
	owners := map[string]Owner{
		"short id":          {Level: vocabkey.LevelSource, ID: src.ID[:15]},
		"short artifact id": {Level: vocabkey.LevelArtifact, ID: src.ID[:15]},
		"short graph id":    {Level: vocabkey.LevelGraph, ID: src.ID[:15]},
		"short citation id": {Level: vocabkey.LevelCitation, ID: src.ID[:15]},
	}
	owners["empty level"] = Owner{Level: "", ID: src.ID}
	owners["page"] = Owner{Level: "page", ID: src.ID}

	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	write := func(f func(tx *database.Tx, o Owner) ([]rowchange.Change, error)) func(Owner) error {
		return func(o Owner) error {
			_, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID},
				func(tx *database.Tx) ([]rowchange.Change, error) {
					return f(tx, o)
				})
			return err
		}
	}
	ops := map[string]func(Owner) error{
		"Set": write(func(tx *database.Tx, o Owner) ([]rowchange.Change, error) {
			_, ch, err := Set(tx, userID, o, Input{FieldID: doc.ID, ValueText: "x"})
			return ch, err
		}),
		"Clear": write(func(tx *database.Tx, o Owner) ([]rowchange.Change, error) {
			return Clear(tx, userID, o, doc.ID)
		}),
		"DismissSuggestion": write(func(tx *database.Tx, o Owner) ([]rowchange.Change, error) {
			return DismissSuggestion(tx, userID, o, doc.ID)
		}),
		"Reorder": write(func(tx *database.Tx, o Owner) ([]rowchange.Change, error) {
			return Reorder(tx, userID, o, [][]byte{doc.ID})
		}),
		"CreateAll": write(func(tx *database.Tx, o Owner) ([]rowchange.Change, error) {
			return CreateAll(tx, userID, o, Draft{Values: []Input{{FieldID: doc.ID, ValueText: "x"}}})
		}),
		"Apply": write(func(tx *database.Tx, o Owner) ([]rowchange.Change, error) {
			return Apply(tx, userID, o, Draft{Values: []Input{{FieldID: doc.ID, ValueText: "x"}}})
		}),
		"ListByOwnersTx": func(o Owner) error {
			tx, err := db.Begin()
			if err != nil {
				return err
			}
			defer tx.Rollback()
			_, err = ListByOwnersTx(tx, []Owner{o})
			return err
		},
		"ListWorkspace": func(o Owner) error { _, err := ListWorkspace(c, o); return err },
		"ReadDraftTx": func(o Owner) error {
			tx, err := db.Begin()
			if err != nil {
				return err
			}
			defer tx.Rollback()
			_, err = ReadDraftTx(tx, o)
			return err
		},
	}
	for opName, op := range ops {
		for ownerName, o := range owners {
			if err := op(o); !errors.Is(err, ErrInvalid) {
				t.Fatalf("%s on %s owner = %v, want ErrInvalid", opName, ownerName, err)
			}
			n := 0
			for _, st := range stores {
				n += countRows(t, c, st.values) + countRows(t, c, st.layout)
			}
			if n != 0 {
				t.Fatalf("%s on %s owner wrote %d rows", opName, ownerName, n)
			}
		}
	}
	good := sourceOwner(src.ID)
	if _, err := ReadDraftTx(nil, good); !errors.Is(err, ErrInvalid) {
		t.Fatalf("ReadDraftTx(nil tx) = %v", err)
	}
	if _, err := ListByOwnersTx(nil, []Owner{good}); !errors.Is(err, ErrInvalid) {
		t.Fatalf("ListByOwnersTx(nil tx) = %v", err)
	}
}

func TestListWorkspaces(t *testing.T) {
	c, userID := testWorld(t)
	cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	other, _, err := writes.Run(c, writes.Op{Action: "create_source_type", UserID: userID},
		func(tx *database.Tx) (sourcetypes.Type, []rowchange.Change, error) {
			return sourcetypes.Create(tx, sourcetypes.CreateInput{Label: "Ledger"})
		})
	if err != nil {
		t.Fatal(err)
	}
	f1, err := runFieldCreate(c, "Shelf mark", metadatafields.DataTypeText, "")
	if err != nil {
		t.Fatal(err)
	}
	f2, err := runFieldCreate(c, "Volume", metadatafields.DataTypeText, "")
	if err != nil {
		t.Fatal(err)
	}
	for _, f := range []metadatafields.Field{f2, f1} {
		if err := sourcevocabtest.Append(c, other.ID, f.ID); err != nil {
			t.Fatal(err)
		}
	}
	a := newSource(t, c, userID, cert.ID, "Birth of Alice")
	b := newSource(t, c, userID, other.ID, "Ledger 1")
	doc := seededField(t, c, "document_number")
	if _, err := runSet(c, userID, a.ID, Input{FieldID: doc.ID, ValueText: "No. 7", Mark: valuemark.Mark{Supplied: true}}); err != nil {
		t.Fatal(err)
	}

	// The catalog has one connection: read each Source alone before the batch
	// read transaction opens.
	alone := map[string][]WorkspaceEntry{}
	for _, src := range []sources.Source{a, b} {
		ws, err := ListWorkspace(c, sourceOwner(src.ID))
		if err != nil {
			t.Fatal(err)
		}
		alone[src.Title] = ws
	}
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	got, err := listWorkspaces(tx, []Owner{sourceOwner(a.ID), sourceOwner(b.ID)})
	if err != nil {
		t.Fatal(err)
	}
	for _, src := range []sources.Source{a, b} {
		if !reflect.DeepEqual(got[sourceOwner(src.ID).key()].Entries, alone[src.Title]) {
			t.Fatalf("%s: batch\n%+v\nalone\n%+v", src.Title, got[sourceOwner(src.ID).key()].Entries, alone[src.Title])
		}
	}
	// B has no layout: its entries follow the type's suggestion order.
	gotB := got[sourceOwner(b.ID).key()].Entries
	if len(gotB) != 2 || !bytes.Equal(gotB[0].Field.ID, f2.ID) || !bytes.Equal(gotB[1].Field.ID, f1.ID) {
		t.Fatalf("B entries %+v", gotB)
	}
	// A has a layout row for document_number: it leads.
	gotA := got[sourceOwner(a.ID).key()].Entries
	if len(gotA) == 0 || !bytes.Equal(gotA[0].Field.ID, doc.ID) || gotA[0].Value == nil {
		t.Fatalf("A entries %+v", gotA)
	}
	if gotA[0].Value.Mark != (valuemark.Mark{Supplied: true}) {
		t.Fatalf("A's value mark %+v, want supplied", gotA[0].Value.Mark)
	}
}

// applyWorld is a catalog with a Source and four fields: doc and f1, f2 hold
// text and link holds a URL.
func applyWorld(t *testing.T) (c *database.Catalog, userID []byte, src sources.Source, doc, link, f1, f2 metadatafields.Field) {
	t.Helper()
	c, userID = testWorld(t)
	src = birthOfAlice(t, c, userID)
	var err error
	doc = seededField(t, c, "document_number")
	if link, err = runFieldCreate(c, "Web page", metadatafields.DataTypeURL, ""); err != nil {
		t.Fatal(err)
	}
	if f1, err = runFieldCreate(c, "Field one", metadatafields.DataTypeText, ""); err != nil {
		t.Fatal(err)
	}
	if f2, err = runFieldCreate(c, "Field two", metadatafields.DataTypeText, ""); err != nil {
		t.Fatal(err)
	}
	return c, userID, src, doc, link, f1, f2
}

func runApply(c *database.Catalog, userID, sourceID []byte, d Draft) ([]rowchange.Change, error) {
	return runApplyOwner(c, userID, sourceOwner(sourceID), d)
}

// runApplyOwner runs Apply on any owner in its own transaction.
func runApplyOwner(c *database.Catalog, userID []byte, owner Owner, d Draft) ([]rowchange.Change, error) {
	var changes []rowchange.Change
	_, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID},
		func(tx *database.Tx) ([]rowchange.Change, error) {
			var err error
			changes, err = Apply(tx, userID, owner, d)
			return changes, err
		})
	return changes, err
}

// readOwnerDraft is readDraft for any owner.
func readOwnerDraft(t *testing.T, c *database.Catalog, o Owner) Draft {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	d, err := ReadDraftTx(tx, o)
	if err != nil {
		t.Fatal(err)
	}
	return d
}

func readDraft(t *testing.T, c *database.Catalog, sourceID []byte) Draft {
	t.Helper()
	return readOwnerDraft(t, c, sourceOwner(sourceID))
}

func changeShape(ch []rowchange.Change) []string {
	out := make([]string, len(ch))
	for i, c := range ch {
		out[i] = c.Action + " " + c.EntityType
	}
	return out
}

func fieldKeys(c rowchange.Change) []string {
	keys := make([]string, 0, len(c.Fields))
	for k := range c.Fields {
		keys = append(keys, k)
	}
	slices.Sort(keys)
	return keys
}

func TestApply(t *testing.T) {
	tests := []struct {
		name string
		run  func(t *testing.T)
	}{
		{
			name: "an empty owner gets what CreateAll writes",
			run: func(t *testing.T) {
				c, userID, src, doc, link, _, _ := applyWorld(t)
				cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
				if err != nil {
					t.Fatal(err)
				}
				twin := newSource(t, c, userID, cert.ID, "Twin")
				draft := Draft{
					Values: []Input{{FieldID: doc.ID, ValueText: "No. 7"}},
					Layout: []LayoutRow{{FieldID: link.ID, SortOrder: 0}, {FieldID: doc.ID, SortOrder: 1, Dismissed: true}},
				}
				got, err := runApply(c, userID, src.ID, draft)
				if err != nil {
					t.Fatal(err)
				}
				want, err := runCreateAll(c, userID, twin.ID, draft)
				if err != nil {
					t.Fatal(err)
				}
				wantShape := []string{"create source_metadata", "create source_metadata_layout", "create source_metadata_layout"}
				if !slices.Equal(changeShape(got), wantShape) || !slices.Equal(changeShape(want), wantShape) {
					t.Fatalf("apply %v, create-all %v, want %v", changeShape(got), changeShape(want), wantShape)
				}
				if a, b := readDraft(t, c, src.ID), readDraft(t, c, twin.ID); !reflect.DeepEqual(a, b) || len(a.Layout) != 2 || !a.Layout[1].Dismissed {
					t.Fatalf("apply %+v, create-all %+v", a, b)
				}
			},
		},
		{
			name: "a value equal after trimming writes nothing",
			run: func(t *testing.T) {
				c, userID, src, doc, _, _, _ := applyWorld(t)
				if _, err := runSet(c, userID, src.ID, Input{FieldID: doc.ID, ValueText: "No. 7"}); err != nil {
					t.Fatal(err)
				}
				changes, err := runApply(c, userID, src.ID, Draft{Values: []Input{{FieldID: doc.ID, ValueText: "  No. 7  "}}})
				if err != nil || len(changes) != 0 {
					t.Fatalf("changes %+v err %v", changes, err)
				}
			},
		},
		{
			name: "a URL equal after canonicalization writes nothing",
			run: func(t *testing.T) {
				c, userID, src, _, link, _, _ := applyWorld(t)
				if _, err := runSet(c, userID, src.ID, Input{FieldID: link.ID, ValueText: "https://example.org/a"}); err != nil {
					t.Fatal(err)
				}
				changes, err := runApply(c, userID, src.ID, Draft{Values: []Input{{FieldID: link.ID, ValueText: "HTTPS://Example.org/a"}}})
				if err != nil || len(changes) != 0 {
					t.Fatalf("changes %+v err %v", changes, err)
				}
			},
		},
		{
			name: "a value left out is deleted, a changed one updated, its layout row stays",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, f2 := applyWorld(t)
				for _, in := range []Input{{FieldID: f1.ID, ValueText: "x"}, {FieldID: f2.ID, ValueText: "y"}} {
					if _, err := runSet(c, userID, src.ID, in); err != nil {
						t.Fatal(err)
					}
				}
				changes, err := runApply(c, userID, src.ID, Draft{Values: []Input{{FieldID: f1.ID, ValueText: "z"}}})
				if err != nil {
					t.Fatal(err)
				}
				if want := []string{"delete source_metadata", "update source_metadata"}; !slices.Equal(changeShape(changes), want) {
					t.Fatalf("changes %v, want %v", changeShape(changes), want)
				}
				if !slices.Equal(fieldKeys(changes[0]), []string{"field_id", "id", "is_supplied", "is_unknown", "source_id", "value_text"}) {
					t.Fatalf("delete fields %v", fieldKeys(changes[0]))
				}
				if !slices.Equal(fieldKeys(changes[1]), []string{"value_text"}) {
					t.Fatalf("update fields %v", fieldKeys(changes[1]))
				}
				d := readDraft(t, c, src.ID)
				if len(d.Values) != 1 || d.Values[0].ValueText != "z" || len(d.Layout) != 2 {
					t.Fatalf("draft %+v", d)
				}
			},
		},
		{
			name: "a reorder updates sort_order only",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, f2 := applyWorld(t)
				if _, err := runCreateAll(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: f1.ID, SortOrder: 0}, {FieldID: f2.ID, SortOrder: 1}}}); err != nil {
					t.Fatal(err)
				}
				changes, err := runApply(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: f2.ID, SortOrder: 0}, {FieldID: f1.ID, SortOrder: 1}}})
				if err != nil {
					t.Fatal(err)
				}
				if want := []string{"update source_metadata_layout", "update source_metadata_layout"}; !slices.Equal(changeShape(changes), want) {
					t.Fatalf("changes %v", changeShape(changes))
				}
				for _, ch := range changes {
					if !slices.Equal(fieldKeys(ch), []string{"field_id", "sort_order", "source_id"}) {
						t.Fatalf("fields %v", fieldKeys(ch))
					}
				}
				if d := changes[0].Fields["sort_order"]; d.Old != 1 || d.New != 0 {
					t.Fatalf("sort_order %+v", d)
				}
				if f := changes[0].Fields["field_id"]; f.Old != f.New {
					t.Fatalf("field_id %+v", f)
				}
			},
		},
		{
			name: "a dismissal updates dismissed only",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, _ := applyWorld(t)
				if _, err := runCreateAll(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: f1.ID, SortOrder: 0}}}); err != nil {
					t.Fatal(err)
				}
				changes, err := runApply(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: f1.ID, SortOrder: 0, Dismissed: true}}})
				if err != nil {
					t.Fatal(err)
				}
				if len(changes) != 1 || changes[0].Action != "update" || !slices.Equal(fieldKeys(changes[0]), []string{"dismissed", "field_id", "source_id"}) {
					t.Fatalf("changes %+v", changes)
				}
				if d := changes[0].Fields["dismissed"]; d.Old != false || d.New != true {
					t.Fatalf("dismissed %+v", d)
				}
			},
		},
		{
			name: "a layout row the draft leaves out stays",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, f2 := applyWorld(t)
				if _, err := runCreateAll(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: f1.ID, SortOrder: 0}, {FieldID: f2.ID, SortOrder: 1, Dismissed: true}}}); err != nil {
					t.Fatal(err)
				}
				changes, err := runApply(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: f1.ID, SortOrder: 0}}})
				if err != nil || len(changes) != 0 {
					t.Fatalf("changes %+v err %v", changes, err)
				}
				if d := readDraft(t, c, src.ID); len(d.Layout) != 2 || !d.Layout[1].Dismissed {
					t.Fatalf("draft %+v", d)
				}
			},
		},
		{
			name: "an empty draft clears every value and keeps the layout",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, f2 := applyWorld(t)
				for _, in := range []Input{{FieldID: f1.ID, ValueText: "x"}, {FieldID: f2.ID, ValueText: "y"}} {
					if _, err := runSet(c, userID, src.ID, in); err != nil {
						t.Fatal(err)
					}
				}
				changes, err := runApply(c, userID, src.ID, Draft{})
				if err != nil {
					t.Fatal(err)
				}
				if want := []string{"delete source_metadata", "delete source_metadata"}; !slices.Equal(changeShape(changes), want) {
					t.Fatalf("changes %v", changeShape(changes))
				}
				if d := readDraft(t, c, src.ID); len(d.Values) != 0 || len(d.Layout) != 2 {
					t.Fatalf("draft %+v", d)
				}
			},
		},
		{
			name: "ReadDraftTx on a missing source is an empty draft",
			run: func(t *testing.T) {
				c, _, _, _, _, _, _ := applyWorld(t)
				missing := make([]byte, 16)
				missing[15] = 9
				if d := readDraft(t, c, missing); len(d.Values) != 0 || len(d.Layout) != 0 {
					t.Fatalf("draft %+v", d)
				}
			},
		},
		{
			name: "dismissing a field with no layout row creates the row with an owner key",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, _ := applyWorld(t)
				var changes []rowchange.Change
				_, err := writes.RunChanges(c, writes.Op{Action: "dismiss_metadata_suggestion", UserID: userID},
					func(tx *database.Tx) ([]rowchange.Change, error) {
						var err error
						changes, err = DismissSuggestion(tx, userID, sourceOwner(src.ID), f1.ID)
						return changes, err
					})
				if err != nil {
					t.Fatal(err)
				}
				if len(changes) != 1 || changes[0].Action != "create" {
					t.Fatalf("changes %+v", changes)
				}
				for _, k := range []string{"source_id", "field_id"} {
					if d := changes[0].Fields[k]; d.Old != nil || d.New == nil {
						t.Fatalf("%s %+v", k, d)
					}
				}
			},
		},
		{
			name: "refused drafts write nothing",
			run: func(t *testing.T) {
				c, userID, src, doc, _, f1, _ := applyWorld(t)
				missing := make([]byte, 16)
				missing[15] = 9
				rows := func() int {
					return countRows(t, c, "source_metadata") + countRows(t, c, "source_metadata_layout")
				}
				bad := map[string]struct {
					owner []byte
					d     Draft
				}{
					"repeated value field": {src.ID, Draft{Values: []Input{{FieldID: doc.ID, ValueText: "a"}, {FieldID: doc.ID, ValueText: "b"}}}},
					"repeated layout field": {src.ID, Draft{Values: []Input{{FieldID: f1.ID, ValueText: "a"}},
						Layout: []LayoutRow{{FieldID: doc.ID}, {FieldID: doc.ID, SortOrder: 1}}}},
					"blank value":          {src.ID, Draft{Values: []Input{{FieldID: f1.ID, ValueText: "a"}, {FieldID: doc.ID, ValueText: "   "}}}},
					"unknown value field":  {src.ID, Draft{Values: []Input{{FieldID: f1.ID, ValueText: "a"}, {FieldID: missing, ValueText: "b"}}}},
					"unknown layout field": {src.ID, Draft{Values: []Input{{FieldID: f1.ID, ValueText: "a"}}, Layout: []LayoutRow{{FieldID: missing}}}},
					"owner with no row":    {missing, Draft{Values: []Input{{FieldID: f1.ID, ValueText: "a"}}}},
				}
				for name, tc := range bad {
					_, err := runApply(c, userID, tc.owner, tc.d)
					if !errors.Is(err, ErrInvalid) {
						t.Fatalf("%s: got %v", name, err)
					}
					if name != "blank value" && len(errParams(t, err)) != 0 {
						t.Fatalf("%s: params %v", name, errParams(t, err))
					}
					if n := rows(); n != 0 {
						t.Fatalf("%s wrote %d rows", name, n)
					}
				}
			},
		},
		{
			name: "a refused value names its field",
			run: func(t *testing.T) {
				c, userID, src, doc, link, f1, _ := applyWorld(t)
				rows := func() int {
					return countRows(t, c, "source_metadata") + countRows(t, c, "source_metadata_layout")
				}
				want := func(f metadatafields.Field) []string { return []string{database.UUIDString(f.ID)} }
				cases := []struct {
					name string
					run  func() error
					want []string
				}{
					{"blank text", func() error {
						_, err := runApply(c, userID, src.ID, Draft{Values: []Input{{FieldID: f1.ID, ValueText: "a"}, {FieldID: doc.ID, ValueText: "   "}}})
						return err
					}, want(doc)},
					{"bad url", func() error {
						_, err := runApply(c, userID, src.ID, Draft{Values: []Input{{FieldID: link.ID, ValueText: "not a link"}}})
						return err
					}, want(link)},
					{"first refused in draft order", func() error {
						_, err := runApply(c, userID, src.ID, Draft{Values: []Input{{FieldID: link.ID, ValueText: "x"}, {FieldID: doc.ID, ValueText: " "}}})
						return err
					}, want(link)},
					{"CreateAll", func() error {
						_, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: link.ID, ValueText: "x"}}})
						return err
					}, want(link)},
				}
				for _, tc := range cases {
					err := tc.run()
					if !errors.Is(err, ErrInvalid) {
						t.Fatalf("%s: got %v", tc.name, err)
					}
					if got := errParams(t, err); !reflect.DeepEqual(got, tc.want) {
						t.Fatalf("%s: params %v, want %v", tc.name, got, tc.want)
					}
					if n := rows(); n != 0 {
						t.Fatalf("%s wrote %d rows", tc.name, n)
					}
				}
			},
		},
		{
			name: "CreateAll refuses an owner that holds a layout row",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, f2 := applyWorld(t)
				if _, err := runCreateAll(c, userID, src.ID, Draft{Layout: []LayoutRow{{FieldID: f1.ID}}}); err != nil {
					t.Fatal(err)
				}
				if _, err := runCreateAll(c, userID, src.ID, Draft{Values: []Input{{FieldID: f2.ID, ValueText: "x"}}}); !errors.Is(err, ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
		{
			name: "a draft carries marks, and a mark-only edit is one update",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, f2 := applyWorld(t)
				o := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
				apply := func(d Draft) ([]rowchange.Change, error) {
					var changes []rowchange.Change
					_, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID},
						func(tx *database.Tx) ([]rowchange.Change, error) {
							var err error
							changes, err = Apply(tx, userID, o, d)
							return changes, err
						})
					return changes, err
				}
				d := Draft{Values: []Input{
					{FieldID: f1.ID, Mark: valuemark.Mark{Unknown: true}},
					{FieldID: f2.ID, ValueText: "https://x.org/1", Mark: valuemark.Mark{Supplied: true}},
				}}
				if _, err := apply(d); err != nil {
					t.Fatal(err)
				}
				got := readOwnerDraft(t, c, o)
				if len(got.Values) != 2 || got.Values[0].Mark != d.Values[0].Mark || got.Values[1].Mark != d.Values[1].Mark ||
					got.Values[0].ValueText != "" || got.Values[1].ValueText != "https://x.org/1" {
					t.Fatalf("draft %+v", got.Values)
				}
				// Only the mark of the second value changes.
				d.Values[1].Mark = valuemark.Mark{}
				changes, err := apply(d)
				if err != nil {
					t.Fatal(err)
				}
				if len(changes) != 1 || changes[0].Action != rowchange.ActionUpdate || !slices.Equal(fieldKeys(changes[0]), []string{"is_supplied"}) {
					t.Fatalf("changes %+v", changes)
				}
			},
		},
		{
			name: "a draft settles each mark against its text",
			run: func(t *testing.T) {
				c, userID, src, _, _, f1, f2 := applyWorld(t)
				o := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
				apply := func(d Draft) ([]rowchange.Change, error) {
					var changes []rowchange.Change
					_, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID},
						func(tx *database.Tx) ([]rowchange.Change, error) {
							var err error
							changes, err = Apply(tx, userID, o, d)
							return changes, err
						})
					return changes, err
				}
				if _, err := apply(Draft{Values: []Input{
					{FieldID: f1.ID, ValueText: "ok"},
					{FieldID: f2.ID, ValueText: "text", Mark: valuemark.Mark{Unknown: true}},
				}}); err != nil {
					t.Fatal(err)
				}
				got := readOwnerDraft(t, c, o)
				if len(got.Values) != 2 {
					t.Fatalf("draft %+v", got.Values)
				}
				for _, v := range got.Values {
					if v.Mark != (valuemark.Mark{}) || v.ValueText == "" {
						t.Fatalf("stored %+v, want text and no mark", v)
					}
				}
				d := Draft{Values: []Input{
					{FieldID: f1.ID, Mark: valuemark.Mark{Unknown: true}},
					{FieldID: f2.ID, ValueText: "text"},
				}}
				changes, err := apply(d)
				if err != nil {
					t.Fatal(err)
				}
				if len(changes) != 1 || changes[0].Action != rowchange.ActionUpdate {
					t.Fatalf("changes %+v", changes)
				}
				if got := readOwnerDraft(t, c, o); got.Values[0].Mark != (valuemark.Mark{Unknown: true}) || got.Values[0].ValueText != "" {
					t.Fatalf("f1 %+v, want unknown", got.Values[0])
				}
				if changes, err := apply(d); err != nil || len(changes) != 0 {
					t.Fatalf("repeat = %v, %d changes", err, len(changes))
				}
			},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, tt.run)
	}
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

func countRows(t *testing.T, c *database.Catalog, table string) int {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	var n int
	if err := db.QueryRow(`SELECT COUNT(*) FROM ` + table).Scan(&n); err != nil {
		t.Fatal(err)
	}
	return n
}

func TestListByOwnersTx(t *testing.T) {
	c, userID, a, _, _, f1, f2 := applyWorld(t)
	cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	b := newSource(t, c, userID, cert.ID, "B")
	empty := newSource(t, c, userID, cert.ID, "C")
	for _, set := range []struct {
		src sources.Source
		in  Input
	}{
		{a, Input{FieldID: f2.ID, ValueText: "a2"}},
		{a, Input{FieldID: f1.ID, ValueText: "a1"}},
		{b, Input{FieldID: f1.ID, ValueText: "b1"}},
	} {
		if _, err := runSet(c, userID, set.src.ID, set.in); err != nil {
			t.Fatal(err)
		}
	}
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()

	rows, err := ListByOwnersTx(tx, []Owner{sourceOwner(b.ID), sourceOwner(a.ID), sourceOwner(empty.ID), sourceOwner(a.ID)})
	if err != nil {
		t.Fatal(err)
	}
	first, second := a, b
	if bytes.Compare(a.ID, b.ID) > 0 {
		first, second = b, a
	}
	if len(rows) != 3 {
		t.Fatalf("rows %+v", rows)
	}
	if !bytes.Equal(rows[0].Owner.ID, first.ID) || rows[0].Owner.Level != vocabkey.LevelSource {
		t.Fatalf("first row owner %+v, want %x", rows[0].Owner, first.ID)
	}
	if !bytes.Equal(rows[2].Owner.ID, second.ID) {
		t.Fatalf("last row owner %+v, want %x", rows[2].Owner, second.ID)
	}
	if bytes.Equal(first.ID, a.ID) {
		if !bytes.Equal(rows[0].FieldID, f1.ID) || !bytes.Equal(rows[1].FieldID, f2.ID) || rows[0].ValueText != "a1" {
			t.Fatalf("A rows out of field-id order: %+v", rows[:2])
		}
	}

	if none, err := ListByOwnersTx(tx, nil); err != nil || none != nil {
		t.Fatalf("nil owners = %+v, %v", none, err)
	}
	if _, err := ListByOwnersTx(tx, []Owner{sourceOwner(a.ID), {Level: vocabkey.LevelCitation, ID: a.ID[:15]}}); !errors.Is(err, ErrInvalid) {
		t.Fatalf("short owner id = %v", err)
	}

	listByOwnersBatches(t)
}

// listByOwnersBatches is TestListByOwnersTx's cases over more owners than one
// sqlbatch IN list holds: the rows still come back by owner id then field id,
// and the workspace read finds every owner's type, values and layout.
func listByOwnersBatches(t *testing.T) {
	t.Helper()
	c, userID, _, _, _, f1, f2 := applyWorld(t)
	cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	n := sqlbatch.Size*2 + 201
	owners := make([]Owner, 0, n)
	_, err = writes.RunChanges(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		var changes []rowchange.Change
		for i := 0; i < n; i++ {
			src, ch, err := sources.Create(tx, userID, sources.CreateInput{SourceTypeID: cert.ID, Title: "S"})
			if err != nil {
				return nil, err
			}
			changes = append(changes, ch...)
			o := sourceOwner(src.ID)
			for _, f := range []metadatafields.Field{f2, f1} {
				_, ch, err := Set(tx, userID, o, Input{FieldID: f.ID, ValueText: "v"})
				if err != nil {
					return nil, err
				}
				changes = append(changes, ch...)
			}
			owners = append(owners, o)
		}
		return changes, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	rand.New(rand.NewSource(1)).Shuffle(len(owners), func(i, j int) { owners[i], owners[j] = owners[j], owners[i] })
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()

	t.Run("order holds across batches", func(t *testing.T) {
		rows, err := ListByOwnersTx(tx, owners)
		if err != nil {
			t.Fatal(err)
		}
		if len(rows) != 2*n {
			t.Fatalf("got %d rows, want %d", len(rows), 2*n)
		}
		for i := 1; i < len(rows); i++ {
			prev, cur := rows[i-1], rows[i]
			byOwner := bytes.Compare(prev.Owner.ID, cur.Owner.ID)
			if byOwner > 0 || (byOwner == 0 && bytes.Compare(prev.FieldID, cur.FieldID) >= 0) {
				t.Fatalf("row %d out of order: %x/%x then %x/%x", i, prev.Owner.ID, prev.FieldID, cur.Owner.ID, cur.FieldID)
			}
		}
	})
	t.Run("workspaces read every owner", func(t *testing.T) {
		got, err := listWorkspaces(tx, owners)
		if err != nil {
			t.Fatal(err)
		}
		if len(got) != n {
			t.Fatalf("got %d owners, want %d", len(got), n)
		}
		for _, o := range owners {
			if len(got[o.key()].Entries) == 0 {
				t.Fatalf("owner %x has no entries", o.ID)
			}
		}
	})
}

// newLevelOwner makes one more owner at the level on the Source: an Artifact
// (linked to its graphs) or a bare graph inserted by SQL, since a graph made
// through evidencegraphs.Create needs an Artifact and keeps its last one.
func newLevelOwner(t testing.TB, c *database.Catalog, userID []byte, src sources.Source, level vocabkey.Level) Owner {
	t.Helper()
	switch level {
	case vocabkey.LevelArtifact:
		a, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Page"})
		if err != nil {
			t.Fatal(err)
		}
		return Owner{Level: level, ID: a.ID}
	case vocabkey.LevelGraph:
		db, err := c.DB()
		if err != nil {
			t.Fatal(err)
		}
		id, err := uuid.NewV7()
		if err != nil {
			t.Fatal(err)
		}
		if _, err := db.Exec(`INSERT INTO evidence_graphs (id, source_id, name) VALUES (?, ?, ?)`, id[:], src.ID, "Household"); err != nil {
			t.Fatal(err)
		}
		c.Graph().Drop()
		return Owner{Level: level, ID: id[:]}
	case vocabkey.LevelCitation:
		a, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Page"})
		if err != nil {
			t.Fatal(err)
		}
		g := evidencegraphstest.SoleGraph(t, c, src.ID)
		cit, err := citationstest.Create(c, userID, citations.CreateInput{ArtifactID: a.ID, GraphID: g.ID})
		if err != nil {
			t.Fatal(err)
		}
		return Owner{Level: level, ID: cit.ID}
	}
	t.Fatalf("no fixture for level %s", level)
	return Owner{}
}

// TestOwnerTables runs every operation on an Artifact owner and a graph owner:
// each writes its own level's tables and nothing else.
func TestOwnerTables(t *testing.T) {
	tables := map[vocabkey.Level]struct{ values, layout, column string }{
		vocabkey.LevelArtifact: {"artifact_metadata", "artifact_metadata_layout", "artifact_id"},
		vocabkey.LevelGraph:    {"evidence_graph_metadata", "evidence_graph_metadata_layout", "graph_id"},
		vocabkey.LevelCitation: {"citation_metadata", "citation_metadata_layout", "citation_id"},
	}
	for _, level := range []vocabkey.Level{vocabkey.LevelArtifact, vocabkey.LevelGraph, vocabkey.LevelCitation} {
		t.Run(string(level), func(t *testing.T) {
			tb := tables[level]
			c, userID, src, doc, _, f1, f2 := applyWorld(t)
			cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
			if err != nil {
				t.Fatal(err)
			}
			if err := sourcevocabtest.Append(c, cert.ID, doc.ID); err != nil {
				t.Fatal(err)
			}
			// The type's one list reaches every owner: f2 is suggested too.
			if err := sourcevocabtest.Append(c, cert.ID, f2.ID); err != nil {
				t.Fatal(err)
			}
			if _, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Anchor"}); err != nil {
				t.Fatal(err)
			}
			o := newLevelOwner(t, c, userID, src, level)

			// The board holds document_number suggested and unset, and f2
			// suggested (the seeded certificate suggests more besides).
			ws, err := ListWorkspace(c, o)
			if err != nil {
				t.Fatal(err)
			}
			var sawDoc, sawF2 bool
			for _, e := range ws {
				switch {
				case bytes.Equal(e.Field.ID, doc.ID):
					sawDoc = e.Suggested && e.Value == nil
				case bytes.Equal(e.Field.ID, f2.ID):
					sawF2 = e.Suggested
				}
			}
			if !sawDoc || !sawF2 {
				t.Fatalf("workspace = %+v, want document_number and f2 suggested and unset", ws)
			}

			run := func(f func(tx *database.Tx) ([]rowchange.Change, error)) []rowchange.Change {
				t.Helper()
				var changes []rowchange.Change
				_, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID},
					func(tx *database.Tx) ([]rowchange.Change, error) {
						var err error
						changes, err = f(tx)
						return changes, err
					})
				if err != nil {
					t.Fatal(err)
				}
				return changes
			}
			ownerIs := func(ch rowchange.Change) bool {
				return ch.Fields[tb.column].New == database.UUIDString(o.ID) || ch.Fields[tb.column].Old == database.UUIDString(o.ID)
			}

			changes := run(func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := Set(tx, userID, o, Input{FieldID: doc.ID, ValueText: "No. 7"})
				return ch, err
			})
			if len(changes) != 2 || changes[0].EntityType != tb.values || !ownerIs(changes[0]) ||
				changes[1].EntityType != tb.layout || !ownerIs(changes[1]) {
				t.Fatalf("Set changes = %+v, want a %s create and a %s create carrying %s", changes, tb.values, tb.layout, tb.column)
			}
			if n := countRows(t, c, tb.values); n != 1 {
				t.Fatalf("%s rows = %d", tb.values, n)
			}
			if n := countRows(t, c, "source_metadata") + countRows(t, c, "source_metadata_layout"); n != 0 {
				t.Fatalf("Source tables hold %d rows", n)
			}

			run(func(tx *database.Tx) ([]rowchange.Change, error) { return Clear(tx, userID, o, doc.ID) })
			if n := countRows(t, c, tb.values); n != 0 {
				t.Fatalf("Clear left %d values", n)
			}
			changes = run(func(tx *database.Tx) ([]rowchange.Change, error) { return DismissSuggestion(tx, userID, o, doc.ID) })
			if len(changes) != 1 || changes[0].EntityType != tb.layout || !ownerIs(changes[0]) {
				t.Fatalf("DismissSuggestion changes = %+v, want one %s change carrying %s", changes, tb.layout, tb.column)
			}
			run(func(tx *database.Tx) ([]rowchange.Change, error) {
				return Reorder(tx, userID, o, [][]byte{f2.ID, f1.ID, doc.ID})
			})
			draft := Draft{
				Values: []Input{{FieldID: f1.ID, ValueText: "a"}},
				Layout: []LayoutRow{{FieldID: f1.ID, SortOrder: 0}, {FieldID: doc.ID, SortOrder: 1, Dismissed: true}},
			}
			run(func(tx *database.Tx) ([]rowchange.Change, error) { return Apply(tx, userID, o, draft) })

			db, err := c.DB()
			if err != nil {
				t.Fatal(err)
			}
			tx, err := db.Begin()
			if err != nil {
				t.Fatal(err)
			}
			defer tx.Rollback()
			got, err := ReadDraftTx(tx, o)
			if err != nil {
				t.Fatal(err)
			}
			if len(got.Values) != 1 || !bytes.Equal(got.Values[0].FieldID, f1.ID) || got.Values[0].ValueText != "a" {
				t.Fatalf("draft values = %+v", got.Values)
			}
			rows, err := ListByOwnersTx(tx, []Owner{o})
			if err != nil {
				t.Fatal(err)
			}
			if len(rows) != 1 || rows[0].Owner.Level != level || !bytes.Equal(rows[0].Owner.ID, o.ID) {
				t.Fatalf("ListByOwnersTx = %+v", rows)
			}
			if err := tx.Rollback(); err != nil {
				t.Fatal(err)
			}

			// CreateAll on a fresh owner of the level.
			o2 := newLevelOwner(t, c, userID, src, level)
			run(func(tx *database.Tx) ([]rowchange.Change, error) { return CreateAll(tx, userID, o2, draft) })
			if n := countRows(t, c, tb.values); n != 2 {
				t.Fatalf("%s rows after CreateAll = %d", tb.values, n)
			}

			// A missing owner is refused.
			missing := Owner{Level: level, ID: bytes.Repeat([]byte{9}, 16)}
			_, _, err = writes.Run(c, writes.Op{Action: "update_metadata", UserID: userID},
				func(tx *database.Tx) (Row, []rowchange.Change, error) {
					return Set(tx, userID, missing, Input{FieldID: doc.ID, ValueText: "x"})
				})
			if !errors.Is(err, ErrInvalid) {
				t.Fatalf("Set on missing owner = %v, want ErrInvalid", err)
			}
			// Every other write is refused the same way and leaves no row.
			// Clear is not: it releases nothing and returns no changes, as at
			// every level.
			values, layout := countRows(t, c, tb.values), countRows(t, c, tb.layout)
			for name, f := range map[string]func(tx *database.Tx) ([]rowchange.Change, error){
				"DismissSuggestion": func(tx *database.Tx) ([]rowchange.Change, error) {
					return DismissSuggestion(tx, userID, missing, doc.ID)
				},
				"Reorder": func(tx *database.Tx) ([]rowchange.Change, error) {
					return Reorder(tx, userID, missing, [][]byte{doc.ID})
				},
				"Apply":     func(tx *database.Tx) ([]rowchange.Change, error) { return Apply(tx, userID, missing, draft) },
				"CreateAll": func(tx *database.Tx) ([]rowchange.Change, error) { return CreateAll(tx, userID, missing, draft) },
			} {
				if _, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID}, f); !errors.Is(err, ErrInvalid) {
					t.Fatalf("%s on missing owner = %v, want ErrInvalid", name, err)
				}
			}
			if v, l := countRows(t, c, tb.values), countRows(t, c, tb.layout); v != values || l != layout {
				t.Fatalf("rows %d and %d after refused writes, want %d and %d", v, l, values, layout)
			}
			clearChanges := run(func(tx *database.Tx) ([]rowchange.Change, error) { return Clear(tx, userID, missing, doc.ID) })
			if len(clearChanges) != 0 {
				t.Fatalf("Clear on missing owner = %+v, want no changes", clearChanges)
			}
		})
	}
}

// TestListWorkspacesExported reads many owners at once: the lists are
// index-aligned, a repeated owner gets the same list, and each equals the
// owner read alone.
func TestListWorkspacesExported(t *testing.T) {
	c, userID, src, doc, _, _, _ := applyWorld(t)
	cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	if err := sourcevocabtest.Append(c, cert.ID, doc.ID); err != nil {
		t.Fatal(err)
	}
	s := sourceOwner(src.ID)
	a1 := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
	a2 := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
	if _, _, err := writes.Run(c, writes.Op{Action: "update_metadata", UserID: userID}, func(tx *database.Tx) (Row, []rowchange.Change, error) {
		return Set(tx, userID, a1, Input{FieldID: doc.ID, ValueText: "No. 7"})
	}); err != nil {
		t.Fatal(err)
	}

	owners := []Owner{s, a1, a2, a1}
	got, err := ListWorkspaces(c, owners)
	if err != nil {
		t.Fatal(err)
	}
	if len(got) != len(owners) {
		t.Fatalf("lists = %d, want %d", len(got), len(owners))
	}
	for i, o := range owners {
		alone, err := ListWorkspace(c, o)
		if err != nil {
			t.Fatal(err)
		}
		if !reflect.DeepEqual(got[i].Entries, alone) {
			t.Errorf("list %d differs from the owner read alone", i)
		}
	}
	if !reflect.DeepEqual(got[1].Entries, got[3].Entries) {
		t.Error("a repeated owner got different lists")
	}
	entryOf := func(entries []WorkspaceEntry) (WorkspaceEntry, bool) {
		for _, e := range entries {
			if bytes.Equal(e.Field.ID, doc.ID) {
				return e, true
			}
		}
		return WorkspaceEntry{}, false
	}
	if e, ok := entryOf(got[1].Entries); !ok || e.Value == nil || e.Value.ValueText != "No. 7" {
		t.Errorf("A1's list = %+v", got[1].Entries)
	}
	if e, ok := entryOf(got[2].Entries); !ok || e.Value != nil || !e.Suggested {
		t.Errorf("A2's list = %+v, want the suggestion unset", got[2].Entries)
	}

	if none, err := ListWorkspaces(c, nil); err != nil || none != nil {
		t.Errorf("no owners = %v, %v; want nil", none, err)
	}
	missing := Owner{Level: vocabkey.LevelGraph, ID: bytes.Repeat([]byte{9}, 16)}
	if _, err := ListWorkspaces(c, []Owner{s, missing}); !errors.Is(err, ErrInvalid) {
		t.Errorf("missing graph owner = %v, want ErrInvalid", err)
	}
}

// TestReadDraftsTx reads many owners' drafts in one pass, index-aligned.
func TestReadDraftsTx(t *testing.T) {
	c, userID, src, doc, _, f1, _ := applyWorld(t)
	a1 := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
	g1 := newLevelOwner(t, c, userID, src, vocabkey.LevelGraph)
	if _, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		_, ch, err := Set(tx, userID, a1, Input{FieldID: doc.ID, ValueText: "No. 7", Mark: valuemark.Mark{Supplied: true}})
		if err != nil {
			return nil, err
		}
		_, more, err := Set(tx, userID, g1, Input{FieldID: f1.ID, Mark: valuemark.Mark{Unknown: true}})
		return append(ch, more...), err
	}); err != nil {
		t.Fatal(err)
	}
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()

	got, err := ReadDraftsTx(tx, []Owner{a1, g1, a1})
	if err != nil {
		t.Fatal(err)
	}
	if len(got) != 3 {
		t.Fatalf("drafts = %d", len(got))
	}
	for i, o := range []Owner{a1, g1, a1} {
		alone, err := ReadDraftTx(tx, o)
		if err != nil {
			t.Fatal(err)
		}
		if !reflect.DeepEqual(got[i], alone) {
			t.Errorf("draft %d = %+v, alone %+v", i, got[i], alone)
		}
	}
	if len(got[0].Values) != 1 || !bytes.Equal(got[0].Values[0].FieldID, doc.ID) ||
		len(got[1].Values) != 1 || !bytes.Equal(got[1].Values[0].FieldID, f1.ID) {
		t.Errorf("drafts = %+v", got)
	}
	// Marks travel into the draft.
	if got[0].Values[0].Mark != (valuemark.Mark{Supplied: true}) || got[0].Values[0].ValueText != "No. 7" ||
		got[1].Values[0].Mark != (valuemark.Mark{Unknown: true}) || got[1].Values[0].ValueText != "" {
		t.Errorf("marks in drafts = %+v", got)
	}
	if none, err := ReadDraftsTx(tx, nil); err != nil || none != nil {
		t.Errorf("no owners = %v, %v; want nil", none, err)
	}
	if _, err := ReadDraftsTx(nil, []Owner{a1}); !errors.Is(err, ErrInvalid) {
		t.Errorf("nil tx = %v, want ErrInvalid", err)
	}
	if _, err := ReadDraftsTx(tx, []Owner{a1, {Level: vocabkey.LevelCitation, ID: a1.ID[:15]}}); !errors.Is(err, ErrInvalid) {
		t.Errorf("short owner id = %v, want ErrInvalid", err)
	}
}

// draftBoardFile is testdata/draft_board_scenarios.json, shared with the Swift
// MetadataDraftHostParityTests: the rules the client's draft board mirrors.
type draftBoardFile struct {
	Suggestions []string        `json:"suggestions"`
	Needed      []string        `json:"needed"`
	Extras      []string        `json:"extras"`
	Scenarios   []draftScenario `json:"scenarios"`
}

type draftScenario struct {
	Name            string        `json:"name"`
	KnownDivergence string        `json:"known_divergence"`
	Seed            []draftAction `json:"seed"`
	Start           draftBoard    `json:"start"`
	Actions         []draftAction `json:"actions"`
	Board           draftBoard    `json:"board"`
	Draft           *struct {
		Values []struct {
			Field string `json:"field"`
			Value string `json:"value"`
		} `json:"values"`
		Layout []struct {
			Field     string `json:"field"`
			SortOrder int    `json:"sortOrder"`
			Dismissed bool   `json:"dismissed"`
		} `json:"layout"`
	} `json:"draft"`
}

type draftAction struct {
	Op     string  `json:"op"`
	Field  string  `json:"field"`
	Value  string  `json:"value"`
	Before *string `json:"before"`
	// Refused is an action the engine refuses with sourcemetadata.invalid.
	Refused bool `json:"refused"`
}

// draftBoard is a board as it is drawn: the saved rows in order, then the empty suggestions.
type draftBoard struct {
	Saved []draftSaved `json:"saved"`
	Empty []string     `json:"empty"`
}

type draftSaved struct {
	Field     string `json:"field"`
	Value     string `json:"value"`
	Suggested bool   `json:"suggested"`
}

func TestDraftBoardScenarios(t *testing.T) {
	raw, err := os.ReadFile("testdata/draft_board_scenarios.json")
	if err != nil {
		t.Fatal(err)
	}
	var file draftBoardFile
	if err := json.Unmarshal(raw, &file); err != nil {
		t.Fatal(err)
	}
	if len(file.Scenarios) == 0 {
		t.Fatal("no scenarios")
	}

	// world is a Source of the seeded type whose fields are named by key.
	type world struct {
		c      *database.Catalog
		userID []byte
		src    sources.Source
		byKey  map[string]metadatafields.Field
	}
	newWorld := func(t *testing.T) world {
		t.Helper()
		c, userID := testWorld(t)
		w := world{c: c, userID: userID, src: birthOfAlice(t, c, userID), byKey: map[string]metadatafields.Field{}}
		// The type's list format reads each needed field outside any group.
		var list string
		for _, key := range file.Needed {
			list += "{meta." + key + "}."
		}
		cert, err := sourcetypes.Lookup(c, "birth_certificate", vocabkey.OriginProvenencia)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := sourcetypestest.SetFormats(c, userID, cert.ID, sourcetypes.Formats{List: list}); err != nil {
			t.Fatal(err)
		}
		for _, key := range file.Suggestions {
			w.byKey[key] = seededField(t, c, key)
		}
		for _, key := range file.Extras {
			f, err := runFieldCreate(c, key, metadatafields.DataTypeText, "")
			if err != nil {
				t.Fatal(err)
			}
			if f.Key != key {
				t.Fatalf("extra %q got key %q", key, f.Key)
			}
			w.byKey[key] = f
		}
		return w
	}
	boardOf := func(t *testing.T, w world) draftBoard {
		t.Helper()
		entries, err := ListWorkspace(w.c, sourceOwner(w.src.ID))
		if err != nil {
			t.Fatal(err)
		}
		board := draftBoard{Saved: []draftSaved{}, Empty: []string{}}
		for _, e := range entries {
			switch {
			case e.Value != nil:
				board.Saved = append(board.Saved, draftSaved{Field: e.Field.Key, Value: e.Value.ValueText, Suggested: e.Suggested})
			case e.Suggested:
				board.Empty = append(board.Empty, e.Field.Key)
			}
		}
		return board
	}
	run := func(t *testing.T, w world, actions []draftAction) {
		t.Helper()
		for _, a := range actions {
			id := w.byKey[a.Field].ID
			var err error
			switch a.Op {
			case "set":
				_, err = runSet(w.c, w.userID, w.src.ID, Input{FieldID: id, ValueText: a.Value})
			case "clear":
				err = runClear(w.c, w.userID, w.src.ID, id)
			case "dismiss":
				err = runDismissSuggestion(w.c, w.userID, w.src.ID, id)
			case "move":
				// The client's drag: saved rows with the moved one before another, then the empty suggestions.
				board := boardOf(t, w)
				var order []string
				for _, s := range board.Saved {
					if s.Field != a.Field {
						order = append(order, s.Field)
					}
				}
				at := len(order)
				if a.Before != nil {
					at = slices.Index(order, *a.Before)
				}
				order = slices.Insert(order, at, a.Field)
				order = append(order, board.Empty...)
				ids := make([][]byte, len(order))
				for i, key := range order {
					ids[i] = w.byKey[key].ID
				}
				err = runReorder(w.c, w.userID, w.src.ID, ids)
			default:
				t.Fatalf("unknown op %q", a.Op)
			}
			if a.Refused {
				if !errors.Is(err, ErrInvalid) {
					t.Fatalf("%s %s: %v, want sourcemetadata.invalid", a.Op, a.Field, err)
				}
				continue
			}
			if err != nil {
				t.Fatalf("%s %s: %v", a.Op, a.Field, err)
			}
		}
	}
	// ordered is the board with its saved rows sorted, for a scenario whose order the draft host
	// is known to differ on.
	ordered := func(b draftBoard) draftBoard {
		b.Saved = slices.Clone(b.Saved)
		slices.SortFunc(b.Saved, func(x, y draftSaved) int { return bytes.Compare([]byte(x.Field), []byte(y.Field)) })
		return b
	}

	for _, sc := range file.Scenarios {
		t.Run(sc.Name, func(t *testing.T) {
			w := newWorld(t)
			run(t, w, sc.Seed)
			if got := boardOf(t, w); !reflect.DeepEqual(got, sc.Start) {
				t.Fatalf("start board\n got %+v\nwant %+v", got, sc.Start)
			}
			run(t, w, sc.Actions)
			if got := boardOf(t, w); !reflect.DeepEqual(got, sc.Board) {
				t.Fatalf("live board\n got %+v\nwant %+v", got, sc.Board)
			}

			// The draft the client sends from the same actions gives the same board.
			w = newWorld(t)
			run(t, w, sc.Seed)
			want := sc.Start
			if sc.Draft != nil {
				var d Draft
				for _, v := range sc.Draft.Values {
					d.Values = append(d.Values, Input{FieldID: w.byKey[v.Field].ID, ValueText: v.Value})
				}
				for _, l := range sc.Draft.Layout {
					d.Layout = append(d.Layout, LayoutRow{FieldID: w.byKey[l.Field].ID, SortOrder: l.SortOrder, Dismissed: l.Dismissed})
				}
				if _, err := runApply(w.c, w.userID, w.src.ID, d); err != nil {
					t.Fatal(err)
				}
				want = sc.Board
			}
			got := boardOf(t, w)
			if sc.KnownDivergence == "order" {
				got, want = ordered(got), ordered(want)
			}
			if !reflect.DeepEqual(got, want) {
				t.Fatalf("applied draft board\n got %+v\nwant %+v", got, want)
			}
		})
	}
}

// ownerOps runs the value writes on any owner, each in its own transaction.
type ownerOps struct {
	t      *testing.T
	c      *database.Catalog
	userID []byte
	owner  Owner
}

func (o ownerOps) set(in Input) (Row, []rowchange.Change, error) {
	o.t.Helper()
	return runSetOwner(o.c, o.userID, o.owner, in)
}

func (o ownerOps) clear(fieldID []byte) []rowchange.Change {
	o.t.Helper()
	changes, err := runClearOwner(o.c, o.userID, o.owner, fieldID)
	if err != nil {
		o.t.Fatal(err)
	}
	return changes
}

// stored is a value row's columns as SQLite holds them.
func (o ownerOps) stored(fieldID []byte) (textNull bool, unknown, supplied, n int) {
	o.t.Helper()
	db, err := o.c.DB()
	if err != nil {
		o.t.Fatal(err)
	}
	st := stores[o.owner.Level]
	err = db.QueryRow(`SELECT COUNT(*) FROM `+st.values+` WHERE field_id = ?`, fieldID).Scan(&n)
	if err != nil {
		o.t.Fatal(err)
	}
	if n == 0 {
		return
	}
	err = db.QueryRow(`SELECT value_text IS NULL, is_unknown, is_supplied FROM `+st.values+` WHERE field_id = ?`, fieldID).
		Scan(&textNull, &unknown, &supplied)
	if err != nil {
		o.t.Fatal(err)
	}
	return
}

func TestValueMarks(t *testing.T) {
	for _, level := range []vocabkey.Level{vocabkey.LevelSource, vocabkey.LevelArtifact, vocabkey.LevelGraph} {
		t.Run(string(level), func(t *testing.T) {
			c, userID, src, doc, link, f1, f2 := applyWorld(t)
			owner := sourceOwner(src.ID)
			if level != vocabkey.LevelSource {
				owner = newLevelOwner(t, c, userID, src, level)
			}
			o := ownerOps{t: t, c: c, userID: userID, owner: owner}
			unknown, supplied := valuemark.Mark{Unknown: true}, valuemark.Mark{Supplied: true}

			// The steps on f1 run in order: each starts from the row the one before left.
			t.Run("unknown, no text, is stored with a NULL text", func(t *testing.T) {
				row, changes, err := o.set(Input{FieldID: f1.ID, Mark: unknown})
				if err != nil || row.Mark != unknown || row.ValueText != "" || len(changes) != 2 {
					t.Fatalf("unknown = %+v, %v, %d changes", row, err, len(changes))
				}
				if textNull, u, s, n := o.stored(f1.ID); n != 1 || !textNull || u != 1 || s != 0 {
					t.Fatalf("stored unknown = %v %d %d %d", textNull, u, s, n)
				}
			})
			t.Run("the same unknown again changes nothing, blank text counting as no text", func(t *testing.T) {
				if _, changes, err := o.set(Input{FieldID: f1.ID, ValueText: "   ", Mark: unknown}); err != nil || len(changes) != 0 {
					t.Fatalf("repeat = %v, %d changes", err, len(changes))
				}
			})
			t.Run("text and no mark over unknown is an update to a plain value", func(t *testing.T) {
				row, changes, err := o.set(Input{FieldID: f1.ID, ValueText: "Lawrence"})
				if err != nil || row.Mark != (valuemark.Mark{}) || row.ValueText != "Lawrence" || len(changes) != 1 || changes[0].Action != rowchange.ActionUpdate {
					t.Fatalf("plain over unknown = %+v, %v, %+v", row, err, changes)
				}
			})
			t.Run("unknown over text again", func(t *testing.T) {
				if _, _, err := o.set(Input{FieldID: f1.ID, Mark: unknown}); err != nil {
					t.Fatal(err)
				}
			})
			t.Run("dismissing a field that holds an unknown value is a no-op", func(t *testing.T) {
				_, err := writes.RunChanges(c, writes.Op{Action: "dismiss_metadata_suggestion", UserID: userID},
					func(tx *database.Tx) ([]rowchange.Change, error) {
						ch, err := DismissSuggestion(tx, userID, owner, f1.ID)
						if len(ch) != 0 {
							t.Errorf("dismiss changes %+v", ch)
						}
						return ch, err
					})
				if err != nil {
					t.Fatal(err)
				}
			})
			t.Run("the field is in use while an unknown value holds it", func(t *testing.T) {
				_, err := writes.RunChanges(c, writes.Op{Action: "delete_metadata_field", UserID: userID},
					func(tx *database.Tx) ([]rowchange.Change, error) {
						return metadatafields.Delete(tx, userID, f1.ID)
					})
				if !errors.Is(err, metadatafields.ErrInUse) {
					t.Fatalf("delete field = %v, want ErrInUse", err)
				}
			})
			t.Run("clearing an unknown value deletes its row", func(t *testing.T) {
				if ch := o.clear(f1.ID); len(ch) != 1 || ch[0].Action != rowchange.ActionDelete {
					t.Fatalf("clear = %+v", ch)
				}
				if _, _, _, n := o.stored(f1.ID); n != 0 {
					t.Fatalf("row left after clear: %d", n)
				}
			})

			// Each mark settles against its text; an empty value with no mark is
			// still refused, and so is supplied with blank text (it settles to
			// no mark, then the blank value is refused).
			settled := []struct {
				name     string
				in       Input
				wantText string
				wantMark valuemark.Mark
			}{
				{"unknown with text", Input{FieldID: f2.ID, ValueText: "Topeka", Mark: unknown}, "Topeka", valuemark.Mark{}},
				{"both marks, no text", Input{FieldID: f2.ID, Mark: valuemark.Mark{Unknown: true, Supplied: true}}, "", unknown},
				{"both marks, text", Input{FieldID: f2.ID, ValueText: "Topeka", Mark: valuemark.Mark{Unknown: true, Supplied: true}}, "Topeka", supplied},
			}
			for _, tt := range settled {
				t.Run("settled: "+tt.name, func(t *testing.T) {
					row, _, err := o.set(tt.in)
					if err != nil || row.ValueText != tt.wantText || row.Mark != tt.wantMark {
						t.Fatalf("set %+v = %+v, %v", tt.in, row, err)
					}
					textNull, u, sp, n := o.stored(f2.ID)
					if n != 1 || textNull != (tt.wantText == "") || (u == 1) != tt.wantMark.Unknown || (sp == 1) != tt.wantMark.Supplied {
						t.Fatalf("stored null=%v %d %d (%d rows)", textNull, u, sp, n)
					}
					o.clear(f2.ID)
				})
			}
			refused := []struct {
				name string
				in   Input
			}{
				{"supplied with blank text", Input{FieldID: f2.ID, ValueText: "  ", Mark: supplied}},
				{"empty with no mark", Input{FieldID: f2.ID}},
			}
			for _, tt := range refused {
				t.Run("refused: "+tt.name, func(t *testing.T) {
					_, changes, err := o.set(tt.in)
					if !errors.Is(err, ErrInvalid) || len(changes) != 0 {
						t.Fatalf("set %+v = %v, want ErrInvalid", tt.in, err)
					}
					if got := errParams(t, err); !slices.Equal(got, []string{database.UUIDString(f2.ID)}) {
						t.Fatalf("params %v", got)
					}
					if _, _, _, n := o.stored(f2.ID); n != 0 {
						t.Fatalf("refused set wrote a row")
					}
				})
			}

			t.Run("supplied text is stored with its mark, and a repeat changes nothing", func(t *testing.T) {
				row, _, err := o.set(Input{FieldID: f2.ID, ValueText: "Topeka", Mark: supplied})
				if err != nil || row.Mark != supplied || row.ValueText != "Topeka" {
					t.Fatalf("supplied = %+v, %v", row, err)
				}
				if _, changes, err := o.set(Input{FieldID: f2.ID, ValueText: "Topeka", Mark: supplied}); err != nil || len(changes) != 0 {
					t.Fatalf("repeat supplied = %v, %d changes", err, len(changes))
				}
			})

			// A url field: unknown has no text; supplied is canonicalized as any url is; a non-link is refused.
			urls := []struct {
				name     string
				in       Input
				wantErr  bool
				wantText string
				wantHref string
				wantU    int
				wantS    int
			}{
				{name: "unknown has no text and no href", in: Input{FieldID: link.ID, Mark: unknown}, wantU: 1},
				{name: "supplied is canonicalized for the href", in: Input{FieldID: link.ID, ValueText: "ancestry.com/x", Mark: supplied},
					wantText: "ancestry.com/x", wantHref: "https://ancestry.com/x", wantS: 1},
				{name: "a supplied non-link is refused", in: Input{FieldID: link.ID, ValueText: "not a link", Mark: supplied}, wantErr: true},
			}
			for _, tt := range urls {
				t.Run("url: "+tt.name, func(t *testing.T) {
					row, _, err := o.set(tt.in)
					if tt.wantErr {
						if !errors.Is(err, ErrInvalid) {
							t.Fatalf("set = %v, want ErrInvalid", err)
						}
						return
					}
					if err != nil || row.ValueText != tt.wantText || row.Mark != tt.in.Mark {
						t.Fatalf("set = %+v, %v", row, err)
					}
					if _, u, s, _ := o.stored(link.ID); u != tt.wantU || s != tt.wantS {
						t.Fatalf("is_unknown %d is_supplied %d", u, s)
					}
					if href := (WorkspaceEntry{Field: link, Value: &row}).OpenHref(); href != tt.wantHref {
						t.Fatalf("href %q, want %q", href, tt.wantHref)
					}
				})
			}

			// The table refuses what Go refuses, for a crafted write.
			db, err := c.DB()
			if err != nil {
				t.Fatal(err)
			}
			st := stores[level]
			crafted := []struct {
				name string
				args []any
			}{
				{"unknown with text", []any{"text", 1, 0}},
				{"supplied with no text", []any{nil, 0, 1}},
				{"both marks", []any{nil, 1, 1}},
				{"is_unknown out of range", []any{"text", 2, 0}},
			}
			for _, tt := range crafted {
				t.Run("crafted insert: "+tt.name, func(t *testing.T) {
					id, err := uuid.NewV7()
					if err != nil {
						t.Fatal(err)
					}
					_, err = db.Exec(st.insert, id[:], owner.ID, doc.ID, tt.args[0], tt.args[1], tt.args[2])
					if err == nil || !database.IsConstraintViolation(err) {
						t.Fatalf("crafted insert %v = %v, want a constraint error", tt.args, err)
					}
				})
			}
		})
	}
}

// markDiff is one field diff a value change is expected to carry.
type markDiff struct {
	key      string
	old, new any
}

// checkChange fails unless ch has exactly the field keys and the diffs listed.
func checkChange(t *testing.T, ch rowchange.Change, keys []string, diffs []markDiff) {
	t.Helper()
	if !slices.Equal(fieldKeys(ch), keys) {
		t.Fatalf("%s keys %v, want %v", ch.Action, fieldKeys(ch), keys)
	}
	for _, w := range diffs {
		if d := ch.Fields[w.key]; d.Old != w.old || d.New != w.new {
			t.Fatalf("%s %s = %+v, want old %v new %v", ch.Action, w.key, d, w.old, w.new)
		}
	}
}

func TestValueMarkChanges(t *testing.T) {
	unknown, supplied := valuemark.Mark{Unknown: true}, valuemark.Mark{Supplied: true}
	// Each case sets prior (if any), then in, and wants the one change in's set
	// makes: its action's field keys and the diffs listed.
	tests := []struct {
		name     string
		prior    []Input // set first, on f2
		in       Input
		onF1     bool // run on f1 instead of f2
		wantKeys []string
		wantDiff []markDiff
	}{
		{name: "create unknown", in: Input{Mark: unknown}, onF1: true,
			wantKeys: []string{"field_id", "id", "is_supplied", "is_unknown", "source_id", "value_text"},
			wantDiff: []markDiff{{"value_text", nil, nil}, {"is_unknown", nil, true}, {"is_supplied", nil, false}}},
		{name: "text over unknown", prior: []Input{{Mark: unknown}}, in: Input{ValueText: "Lawrence"}, onF1: true,
			wantKeys: []string{"is_unknown", "value_text"},
			wantDiff: []markDiff{{"value_text", nil, "Lawrence"}, {"is_unknown", true, false}}},
		{name: "new text on a supplied value", prior: []Input{{ValueText: "A", Mark: supplied}}, in: Input{ValueText: "B", Mark: supplied},
			wantKeys: []string{"value_text"}},
		{name: "supplied to unknown", prior: []Input{{ValueText: "B", Mark: supplied}}, in: Input{Mark: unknown},
			wantKeys: []string{"is_supplied", "is_unknown", "value_text"},
			wantDiff: []markDiff{{"value_text", "B", nil}, {"is_unknown", false, true}, {"is_supplied", true, false}}},
		{name: "text with no mark to unknown has no is_supplied diff", prior: []Input{{ValueText: "A"}}, in: Input{Mark: unknown},
			wantKeys: []string{"is_unknown", "value_text"},
			wantDiff: []markDiff{{"value_text", "A", nil}}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c, userID, src, _, _, f1, f2 := applyWorld(t)
			o := ownerOps{t: t, c: c, userID: userID, owner: sourceOwner(src.ID)}
			field := f2
			if tt.onF1 {
				field = f1
			}
			for _, p := range tt.prior {
				p.FieldID = field.ID
				if _, _, err := o.set(p); err != nil {
					t.Fatal(err)
				}
			}
			tt.in.FieldID = field.ID
			_, changes, err := o.set(tt.in)
			// A first value also records the layout row it creates.
			want := 1
			if len(tt.prior) == 0 {
				want = 2
			}
			if err != nil || len(changes) != want {
				t.Fatalf("changes %+v, %v", changes, err)
			}
			checkChange(t, changes[0], tt.wantKeys, tt.wantDiff)
		})
	}

	t.Run("delete a supplied value", func(t *testing.T) {
		c, userID, src, _, _, _, f2 := applyWorld(t)
		o := ownerOps{t: t, c: c, userID: userID, owner: sourceOwner(src.ID)}
		if _, _, err := o.set(Input{FieldID: f2.ID, ValueText: "A", Mark: supplied}); err != nil {
			t.Fatal(err)
		}
		changes := o.clear(f2.ID)
		if len(changes) != 1 {
			t.Fatalf("changes %+v", changes)
		}
		checkChange(t, changes[0],
			[]string{"field_id", "id", "is_supplied", "is_unknown", "source_id", "value_text"},
			[]markDiff{{"is_unknown", false, nil}, {"is_supplied", true, nil}, {"value_text", "A", nil}})
	})
}

// TestDamagedMarksReadSettled damages stored mark pairs the table checks refuse,
// as a crafted catalog holds them. Every read returns the pair settled for the
// value (valuemark.Settle); a write over the row diffs against the stored pair.
func TestDamagedMarksReadSettled(t *testing.T) {
	unknown, supplied := valuemark.Mark{Unknown: true}, valuemark.Mark{Supplied: true}
	cases := []struct {
		name   string
		in     Input
		damage string
		want   Input
	}{
		{"unknown beside text reads unmarked", Input{ValueText: "Lawrence"}, "is_unknown = 1", Input{ValueText: "Lawrence"}},
		{"both beside text reads supplied", Input{ValueText: "Lawrence", Mark: supplied}, "is_unknown = 1", Input{ValueText: "Lawrence", Mark: supplied}},
		{"both without text reads unknown", Input{Mark: unknown}, "is_supplied = 1", Input{Mark: unknown}},
		{"supplied without text reads unmarked", Input{Mark: unknown}, "is_unknown = 0, is_supplied = 1", Input{}},
		{"supplied beside blank text reads unmarked", Input{ValueText: "Lawrence", Mark: supplied}, "value_text = '  '", Input{ValueText: "  "}},
	}
	for _, level := range []vocabkey.Level{vocabkey.LevelSource, vocabkey.LevelArtifact, vocabkey.LevelGraph} {
		for _, tc := range cases {
			t.Run(string(level)+"/"+tc.name, func(t *testing.T) {
				c, userID, src, _, _, f1, _ := applyWorld(t)
				owner := sourceOwner(src.ID)
				if level != vocabkey.LevelSource {
					owner = newLevelOwner(t, c, userID, src, level)
				}
				o := ownerOps{t: t, c: c, userID: userID, owner: owner}
				in := tc.in
				in.FieldID = f1.ID
				if _, _, err := o.set(in); err != nil {
					t.Fatal(err)
				}
				db := dbtest.MustDB(t, c)
				dbtest.Damage(t, db, `UPDATE `+stores[level].values+` SET `+tc.damage+` WHERE field_id = ?`, f1.ID)

				want := tc.want
				want.FieldID = f1.ID
				tx, err := db.Begin()
				if err != nil {
					t.Fatal(err)
				}
				d, err := ReadDraftTx(tx, owner)
				if err != nil {
					t.Fatal(err)
				}
				rows, err := ListByOwnersTx(tx, []Owner{owner})
				if err != nil {
					t.Fatal(err)
				}
				_ = tx.Rollback()
				if len(d.Values) != 1 || !reflect.DeepEqual(d.Values[0], want) {
					t.Errorf("draft = %+v, want %+v", d.Values, want)
				}
				if len(rows) != 1 || rows[0].ValueText != want.ValueText || rows[0].Mark != want.Mark {
					t.Errorf("rows = %+v, want %+v", rows, want)
				}
				ws, err := ListWorkspace(c, owner)
				if err != nil {
					t.Fatal(err)
				}
				var found bool
				for _, e := range ws {
					if e.Value != nil && bytes.Equal(e.Value.FieldID, f1.ID) {
						found = true
						if e.Value.ValueText != want.ValueText || e.Value.Mark != want.Mark {
							t.Errorf("workspace value = %+v, want %+v", e.Value, want)
						}
					}
				}
				if !found {
					t.Errorf("workspace has no value for the field: %+v", ws)
				}
			})
		}
	}

	t.Run("a write over a damaged row diffs against the stored pair", func(t *testing.T) {
		c, userID, src, _, _, f1, _ := applyWorld(t)
		o := ownerOps{t: t, c: c, userID: userID, owner: sourceOwner(src.ID)}
		if _, _, err := o.set(Input{FieldID: f1.ID, ValueText: "Lawrence"}); err != nil {
			t.Fatal(err)
		}
		dbtest.Damage(t, dbtest.MustDB(t, c), `UPDATE source_metadata SET is_unknown = 1 WHERE field_id = ?`, f1.ID)
		_, changes, err := o.set(Input{FieldID: f1.ID, ValueText: "Lawrence"})
		if err != nil {
			t.Fatal(err)
		}
		if len(changes) != 1 || changes[0].Action != rowchange.ActionUpdate ||
			!reflect.DeepEqual(changes[0].Fields, map[string]rowchange.FieldDiff{"is_unknown": {Old: true, New: false}}) {
			t.Fatalf("changes = %+v, want is_unknown true → false", changes)
		}
		if _, u, s, n := o.stored(f1.ID); n != 1 || u != 0 || s != 0 {
			t.Fatalf("stored = %d %d %d", u, s, n)
		}
	})
}

// vocabWorld is a catalog with a user and the tests' own vocabulary, with no
// product seed: a researcher text field for each of vocabLabels, and the Source
// types testType makes. A seed edit changes no test that uses it.
func vocabWorld(t testing.TB) (c *database.Catalog, userID []byte) {
	t.Helper()
	c, userID = emptyWorld(t)
	for _, label := range vocabLabels {
		if _, err := runFieldCreate(c, label, metadatafields.DataTypeText, ""); err != nil {
			t.Fatal(err)
		}
	}
	return c, userID
}

// vocabLabels are vocabWorld's fields; each key is its label in kebab case.
var vocabLabels = []string{
	"Jurisdiction", "Creator", "Item", "URL", "Provider", "Publisher", "Publication place", "Column",
	"Line number", "Schedule", "Folio", "Author", "Author sort", "Coverage", "Short title", "Medium",
	"Leaf", "Leaf range",
}

// lookupField is the metadata field with the key and origin.
func lookupField(t testing.TB, c *database.Catalog, key, origin string) metadatafields.Field {
	t.Helper()
	f, err := metadatafields.Lookup(c, key, origin)
	if err != nil {
		t.Fatalf("field %s: %v", key, err)
	}
	return f
}

// vocabField is the vocabWorld field with the key.
func vocabField(t testing.TB, c *database.Catalog, key string) metadatafields.Field {
	t.Helper()
	return lookupField(t, c, key, vocabkey.OriginUser)
}

// testType makes a researcher Source type with the formats, suggesting the
// vocabWorld fields with the keys, in order.
func testType(t testing.TB, c *database.Catalog, userID []byte, label string, f sourcetypes.Formats, suggested ...string) sourcetypes.Type {
	t.Helper()
	ty, _, err := writes.Run(c, writes.Op{Action: "create_source_type", UserID: userID},
		func(tx *database.Tx) (sourcetypes.Type, []rowchange.Change, error) {
			return sourcetypes.Create(tx, sourcetypes.CreateInput{Label: label})
		})
	if err != nil {
		t.Fatal(err)
	}
	for _, key := range suggested {
		if err := sourcevocabtest.Append(c, ty.ID, vocabField(t, c, key).ID); err != nil {
			t.Fatal(err)
		}
	}
	if _, err := sourcetypestest.SetFormats(c, userID, ty.ID, f); err != nil {
		t.Fatal(err)
	}
	return ty
}

// tallyFormats is a census-like type: the jurisdiction needed, the creator, item
// and URL used, all four suggested.
var tallyFormats = sourcetypes.Formats{Full: "{meta.jurisdiction}[, {meta.creator}][, {meta.item}][; {meta.url}]."}

// wideFormats reads every key the way a census does: the first needed, the
// rest optional, the short form half of them and the list form two. The scale
// tests use it so each board does a census's annotation work.
func wideFormats(keys []string) sourcetypes.Formats {
	chain := func(keys []string) string {
		out := "{meta." + keys[0] + "}"
		for _, k := range keys[1:] {
			out += "[, {meta." + k + "}]"
		}
		return out + "."
	}
	return sourcetypes.Formats{Full: chain(keys), Short: chain(keys[:(len(keys)+1)/2]), List: chain(keys[:min(2, len(keys))])}
}

func newTally(t testing.TB, c *database.Catalog, userID []byte, label string) sourcetypes.Type {
	t.Helper()
	return testType(t, c, userID, label, tallyFormats, "jurisdiction", "creator", "item", "url")
}

// entryOf is the entry for the field key, and whether the board holds one.
func entryOf(entries []WorkspaceEntry, key string) (WorkspaceEntry, bool) {
	for _, e := range entries {
		if e.Field.Key == key {
			return e, true
		}
	}
	return WorkspaceEntry{}, false
}

// boardOf reads one owner's board.
func boardOf(t *testing.T, c *database.Catalog, o Owner) Board {
	t.Helper()
	boards, err := ListWorkspaces(c, []Owner{o})
	if err != nil {
		t.Fatal(err)
	}
	return boards[0]
}

// ledger is a custom type whose full format reads the line number from a graph, else the Source.
type ledger struct {
	typeID []byte
	line   metadatafields.Field
	src    sources.Source
	graph  Owner
}

// newLedger makes the line-number type (suggesting the line number) in a
// vocabWorld, a Source of it and one graph.
func newLedger(t *testing.T, c *database.Catalog, userID []byte) ledger {
	t.Helper()
	l := ledger{line: vocabField(t, c, "line-number")}
	ty, _, err := writes.Run(c, writes.Op{Action: "create_source_type", UserID: userID},
		func(tx *database.Tx) (sourcetypes.Type, []rowchange.Change, error) {
			return sourcetypes.Create(tx, sourcetypes.CreateInput{Label: "Line ledger"})
		})
	if err != nil {
		t.Fatal(err)
	}
	l.typeID = ty.ID
	if err := sourcevocabtest.Append(c, ty.ID, l.line.ID); err != nil {
		t.Fatal(err)
	}
	l.setFormats(t, c, userID, sourcetypes.Formats{Full: "{meta.line-number}."})
	l.src = newSource(t, c, userID, ty.ID, "Ledger 1")
	l.graph = newLevelOwner(t, c, userID, l.src, vocabkey.LevelGraph)
	return l
}

func (l ledger) setFormats(t *testing.T, c *database.Catalog, userID []byte, f sourcetypes.Formats) {
	t.Helper()
	if _, err := sourcetypestest.SetFormats(c, userID, l.typeID, f); err != nil {
		t.Fatal(err)
	}
}

func TestListWorkspacesAnnotations(t *testing.T) {
	c, userID := vocabWorld(t)
	needed := citationformat.NeedNeeded
	tally := newTally(t, c, userID, "Tally")
	// volume is book-like: the list form reads the author sort, else the author.
	volume := testType(t, c, userID, "Volume", sourcetypes.Formats{
		Full: "{meta.author}, *{source.title}*.",
		List: "{meta.author-sort|meta.author}. *{source.title}*.",
	}, "author")

	t.Run("a type's annotations on the Source and Artifact boards", func(t *testing.T) {
		src := newSource(t, c, userID, tally.ID, "1900 tally")
		art := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
		boards, err := ListWorkspaces(c, []Owner{sourceOwner(src.ID), art})
		if err != nil {
			t.Fatal(err)
		}
		jur, ok := entryOf(boards[0].Entries, "jurisdiction")
		if !ok || !reflect.DeepEqual(jur.Annotation, Annotation{Need: needed}) {
			t.Errorf("jurisdiction = %+v, %v; want needed, not met, no alternatives", jur.Annotation, ok)
		}
		if e, ok := entryOf(boards[0].Entries, "creator"); !ok || e.Annotation.Need != citationformat.NeedUsed {
			t.Errorf("creator = %+v, %v; want used", e.Annotation, ok)
		}
		if e, ok := entryOf(boards[1].Entries, "url"); !ok || e.Annotation.Need != citationformat.NeedUsed {
			t.Errorf("artifact url = %+v, %v; want used", e.Annotation, ok)
		}
		// The type's list is every board's: the fields its formats read at
		// other levels show on the Source board too, empty and suggested.
		for _, key := range []string{"item", "url"} {
			if e, ok := entryOf(boards[0].Entries, key); !ok || !e.Suggested || e.Value != nil || e.Annotation.Need != citationformat.NeedUsed {
				t.Errorf("%s on the Source board = %+v, %v; want an empty suggested used field", key, e, ok)
			}
		}
	})

	t.Run("a Source's jurisdiction is met elsewhere on its Artifact's board", func(t *testing.T) {
		src := newSource(t, c, userID, tally.ID, "Tally of Ada")
		art := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
		gr := newLevelOwner(t, c, userID, src, vocabkey.LevelGraph)
		jur := vocabField(t, c, "jurisdiction")
		jurOn := func(o Owner) WorkspaceEntry {
			e, ok := entryOf(boardOf(t, c, o).Entries, "jurisdiction")
			if !ok {
				t.Fatalf("no jurisdiction entry on the %s board", o.Level)
			}
			return e
		}
		if e := jurOn(art); e.Annotation.Need != needed || e.Annotation.MetElsewhere || e.Value != nil {
			t.Errorf("artifact, no value anywhere = %+v, %v", e.Annotation, e.Value)
		}
		if _, err := runSet(c, userID, src.ID, Input{FieldID: jur.ID, ValueText: "Ottawa County"}); err != nil {
			t.Fatal(err)
		}
		if e := jurOn(art); e.Annotation.Need != needed || !e.Annotation.MetElsewhere || e.Value != nil {
			t.Errorf("artifact, value on the Source = %+v, %v; want needed, met elsewhere, no value", e.Annotation, e.Value)
		}
		if e := jurOn(gr); !e.Annotation.MetElsewhere {
			t.Errorf("graph, value on the Source = %+v; want met elsewhere", e.Annotation)
		}
		if e := jurOn(sourceOwner(src.ID)); e.Annotation.Need != needed || e.Annotation.MetElsewhere {
			t.Errorf("Source board with its own value = %+v; want needed, not met elsewhere", e.Annotation)
		}
	})

	t.Run("a graph's value is below the Source's board", func(t *testing.T) {
		src := newSource(t, c, userID, tally.ID, "Tally of Bea")
		gr := newLevelOwner(t, c, userID, src, vocabkey.LevelGraph)
		if _, _, err := runSetOwner(c, userID, gr, Input{FieldID: vocabField(t, c, "jurisdiction").ID, ValueText: "Ottawa County"}); err != nil {
			t.Fatal(err)
		}
		e, ok := entryOf(boardOf(t, c, sourceOwner(src.ID)).Entries, "jurisdiction")
		if !ok || e.Annotation.Need != needed || e.Annotation.MetElsewhere {
			t.Errorf("Source board = %+v, %v; want needed, not met elsewhere", e.Annotation, ok)
		}
	})

	t.Run("a list-only field is needed on the Source board alone", func(t *testing.T) {
		src := newSource(t, c, userID, volume.ID, "Another book")
		art := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
		if e, ok := entryOf(boardOf(t, c, sourceOwner(src.ID)).Entries, "author-sort"); !ok || e.Annotation.Need != needed {
			t.Errorf("Source board author-sort = %+v, %v; want needed", e.Annotation, ok)
		}
		if e, ok := entryOf(boardOf(t, c, art).Entries, "author-sort"); ok {
			t.Errorf("Artifact board lists author-sort = %+v; the list form reads the Source alone", e.Annotation)
		}
		if err := runDismissOwner(c, userID, art, vocabField(t, c, "author-sort").ID); err != nil {
			t.Errorf("dismissing a list-only field below the Source = %v, want allowed", err)
		}
	})

	t.Run("an unsuggested head shows after the suggestions", func(t *testing.T) {
		portrait := testType(t, c, userID, "Portrait", sourcetypes.Formats{
			Full: "{source.title}[, {meta.medium}].", Short: "{meta.short-title|source.title}.",
		}, "medium")
		src := newSource(t, c, userID, portrait.ID, "Portrait of Alice")
		entries := boardOf(t, c, sourceOwner(src.ID)).Entries
		last := entries[len(entries)-1]
		if last.Field.Key != "short-title" || last.Suggested || last.Value != nil || last.Annotation.Need != citationformat.NeedUsed {
			t.Fatalf("last entry = %+v, want the empty unsuggested used short title", last)
		}
		for _, e := range entries[:len(entries)-1] {
			if !e.Suggested {
				t.Errorf("%s comes before the suggestions end", e.Field.Key)
			}
		}
	})

	t.Run("a valued field the formats read is met elsewhere", func(t *testing.T) {
		src := newSource(t, c, userID, volume.ID, "A book")
		if _, err := runSet(c, userID, src.ID, Input{FieldID: vocabField(t, c, "author").ID, ValueText: "Ada Robins"}); err != nil {
			t.Fatal(err)
		}
		e, ok := entryOf(boardOf(t, c, sourceOwner(src.ID)).Entries, "author-sort")
		if !ok || e.Suggested || e.Annotation.Need != needed || !e.Annotation.MetElsewhere {
			t.Fatalf("author-sort = %+v, %v; want unsuggested, needed, met elsewhere", e, ok)
		}
	})

	t.Run("a valued suggested field is annotated once", func(t *testing.T) {
		src := newSource(t, c, userID, tally.ID, "1910 tally")
		if _, err := runSet(c, userID, src.ID, Input{FieldID: vocabField(t, c, "item").ID, ValueText: "Roll 4"}); err != nil {
			t.Fatal(err)
		}
		n := 0
		for _, e := range boardOf(t, c, sourceOwner(src.ID)).Entries {
			if e.Field.Key == "item" {
				n++
				if e.Value == nil || !e.Suggested || e.Annotation.Need != citationformat.NeedUsed {
					t.Errorf("item = %+v, want a valued suggested field, used", e)
				}
			}
		}
		if n != 1 {
			t.Errorf("item comes out %d times", n)
		}
	})

	t.Run("a valued unsuggested head is annotated once", func(t *testing.T) {
		other := newTally(t, c, userID, "Second tally")
		item := vocabField(t, c, "item")
		if err := sourcevocabtest.Delete(c, other.ID, item.ID); err != nil {
			t.Fatal(err)
		}
		src := newSource(t, c, userID, other.ID, "1920 tally")
		if _, err := runSet(c, userID, src.ID, Input{FieldID: item.ID, ValueText: "Roll 4"}); err != nil {
			t.Fatal(err)
		}
		n := 0
		for _, e := range boardOf(t, c, sourceOwner(src.ID)).Entries {
			if e.Field.Key == "item" {
				n++
				if e.Value == nil || e.Suggested || e.Annotation.Need != citationformat.NeedUsed {
					t.Errorf("item = %+v, want a valued unsuggested head, used", e)
				}
			}
		}
		if n != 1 {
			t.Errorf("item comes out %d times", n)
		}
	})

	t.Run("the line-number type", func(t *testing.T) {
		l := newLedger(t, c, userID)
		note := func() Annotation {
			e, ok := entryOf(boardOf(t, c, l.graph).Entries, "line-number")
			if !ok {
				t.Fatal("no line-number entry on the graph board")
			}
			return e.Annotation
		}
		check := func(name string, got Annotation, met bool) {
			t.Helper()
			want := Annotation{Need: needed, MetElsewhere: met}
			if !reflect.DeepEqual(got, want) {
				t.Errorf("%s = %+v, want %+v", name, got, want)
			}
		}
		check("neither holds it", note(), false)
		if _, err := runSet(c, userID, l.src.ID, Input{FieldID: l.line.ID, ValueText: "14"}); err != nil {
			t.Fatal(err)
		}
		check("the Source holds it", note(), true)
		if _, err := runSet(c, userID, l.src.ID, Input{FieldID: l.line.ID, Mark: valuemark.Mark{Unknown: true}}); err != nil {
			t.Fatal(err)
		}
		check("the Source's is unknown", note(), true)
	})

	t.Run("a type with no formats", func(t *testing.T) {
		ty, _, err := writes.Run(c, writes.Op{Action: "create_source_type", UserID: userID},
			func(tx *database.Tx) (sourcetypes.Type, []rowchange.Change, error) {
				return sourcetypes.Create(tx, sourcetypes.CreateInput{Label: "Plain ledger"})
			})
		if err != nil {
			t.Fatal(err)
		}
		if err := sourcevocabtest.Append(c, ty.ID, vocabField(t, c, "folio").ID); err != nil {
			t.Fatal(err)
		}
		src := newSource(t, c, userID, ty.ID, "Plain")
		b := boardOf(t, c, sourceOwner(src.ID))
		if len(b.Entries) != 1 || !reflect.DeepEqual(b.Entries[0].Annotation, Annotation{}) {
			t.Errorf("entries = %+v, want the one suggestion with no annotation", b.Entries)
		}
		if b.Date.Need != "" {
			t.Errorf("date %+v; want none", b.Date)
		}
	})
}

func TestDismissNeeded(t *testing.T) {
	c, userID := vocabWorld(t)
	layoutRows := func() int { return countRows(t, c, "source_metadata_layout") }

	cert := newSource(t, c, userID, newTally(t, c, userID, "Tally").ID, "Tally of Alice")
	jur := vocabField(t, c, "jurisdiction")
	err := runDismissSuggestion(c, userID, cert.ID, jur.ID)
	if !errors.Is(err, ErrInvalid) {
		t.Fatalf("dismissing a needed field = %v, want ErrInvalid", err)
	}
	if got := errParams(t, err); !reflect.DeepEqual(got, []string{database.UUIDString(jur.ID)}) {
		t.Errorf("params = %v, want the field's id", got)
	}
	if n := layoutRows(); n != 0 {
		t.Errorf("%d layout rows after a refused dismissal", n)
	}

	t.Run("a needed field is refused on a graph board too", func(t *testing.T) {
		gr := newLevelOwner(t, c, userID, cert, vocabkey.LevelGraph)
		if err := runDismissOwner(c, userID, gr, jur.ID); !errors.Is(err, ErrInvalid) {
			t.Fatalf("dismissing a needed field on a graph = %v, want ErrInvalid", err)
		}
	})

	t.Run("a dismissed row for a needed field still shows, in its place", func(t *testing.T) {
		if _, err := runApply(c, userID, cert.ID, Draft{Layout: []LayoutRow{{FieldID: jur.ID, SortOrder: 0, Dismissed: true}}}); err != nil {
			t.Fatal(err)
		}
		entries := boardOf(t, c, sourceOwner(cert.ID)).Entries
		if len(entries) == 0 || entries[0].Field.Key != "jurisdiction" {
			t.Fatalf("entries lead with %+v, want jurisdiction at its layout position", entries)
		}
	})

	t.Run("a used unsuggested field hides when dismissed", func(t *testing.T) {
		register := testType(t, c, userID, "Register", sourcetypes.Formats{List: "{source.title}[, {meta.coverage}]."})
		reg := newSource(t, c, userID, register.ID, "Register")
		cov := vocabField(t, c, "coverage")
		if e, ok := entryOf(boardOf(t, c, sourceOwner(reg.ID)).Entries, "coverage"); !ok || e.Suggested || e.Annotation.Need != citationformat.NeedUsed {
			t.Fatalf("coverage = %+v, %v; want unsuggested, used", e, ok)
		}
		if err := runDismissSuggestion(c, userID, reg.ID, cov.ID); err != nil {
			t.Fatal(err)
		}
		if _, ok := entryOf(boardOf(t, c, sourceOwner(reg.ID)).Entries, "coverage"); ok {
			t.Error("a dismissed used field is still on the board")
		}
	})

	t.Run("a used suggested field is dismissed as before", func(t *testing.T) {
		census := newSource(t, c, userID, newTally(t, c, userID, "Second tally").ID, "1900 tally")
		creator := vocabField(t, c, "creator")
		before := layoutRows()
		if err := runDismissSuggestion(c, userID, census.ID, creator.ID); err != nil {
			t.Fatal(err)
		}
		if layoutRows() != before+1 {
			t.Errorf("layout rows %d, want %d", layoutRows(), before+1)
		}
		if _, ok := entryOf(boardOf(t, c, sourceOwner(census.ID)).Entries, "creator"); ok {
			t.Error("a dismissed suggestion is still on the board")
		}
	})
}

func TestAnnotationsFollowFormats(t *testing.T) {
	c, userID := vocabWorld(t)
	l := newLedger(t, c, userID)
	line := func() (WorkspaceEntry, bool) { return entryOf(boardOf(t, c, l.graph).Entries, "line-number") }
	if _, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return Apply(tx, userID, l.graph, Draft{Layout: []LayoutRow{{FieldID: l.line.ID, SortOrder: 0, Dismissed: true}}})
	}); err != nil {
		t.Fatal(err)
	}
	if e, ok := line(); !ok || e.Annotation.Need != citationformat.NeedNeeded {
		t.Fatalf("with the format, line-number = %+v, %v; want shown and needed despite its dismissed row", e, ok)
	}

	l.setFormats(t, c, userID, sourcetypes.Formats{})
	if e, ok := line(); ok {
		t.Errorf("formats cleared: the dismissed suggestion = %+v is back", e)
	}
	// The kept layout row hides it again; clearing the dismissal's row is the editor's job.
	b := boardOf(t, c, l.graph)
	for _, e := range b.Entries {
		if e.Annotation.Need != "" {
			t.Errorf("formats cleared: %s still annotated %+v", e.Field.Key, e.Annotation)
		}
	}
}

func TestAnnotationsDanglingField(t *testing.T) {
	c, userID := vocabWorld(t)
	l := newLedger(t, c, userID)
	dangling := uuid.New()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	full := "{meta.#" + uuid.UUID(l.line.ID).String() + "|meta.#" + dangling.String() + "}.{meta.#" + dangling.String() + "}"
	if _, err := db.Exec(`UPDATE source_types SET citation_full = ? WHERE id = ?`, full, l.typeID); err != nil {
		t.Fatal(err)
	}
	if entries := boardOf(t, c, sourceOwner(l.src.ID)).Entries; len(entries) != 1 || entries[0].Field.Key != "line-number" {
		t.Errorf("source board = %+v, want the line number alone and no entry for a dangling head", entries)
	}
	e, ok := entryOf(boardOf(t, c, l.graph).Entries, "line-number")
	if !ok || e.Annotation.Need != citationformat.NeedNeeded || len(e.Annotation.Alternatives) != 0 || e.Annotation.MetElsewhere {
		t.Errorf("graph line-number = %+v, %v; want needed with no alternative", e.Annotation, ok)
	}
}

func TestSourceBoardBuiltins(t *testing.T) {
	c, userID := vocabWorld(t)
	// tally's date stands outside any group; report reads a leaf, else a leaf range.
	tally := newSource(t, c, userID, testType(t, c, userID, "Tally", sourcetypes.Formats{Full: "{source.date:year} tally, {source.title}."}).ID, "1900 tally")
	report := testType(t, c, userID, "Report", sourcetypes.Formats{Full: "*{source.title}*, {meta.leaf|meta.leaf-range}."}, "leaf")
	court := newSource(t, c, userID, report.ID, "Report")
	plain := sourcetypesLedger(t, c, userID)

	if b := boardOf(t, c, sourceOwner(tally.ID)); b.Date.Need != citationformat.NeedNeeded || b.Date.MetElsewhere {
		t.Errorf("tally date %+v; want needed and unmet", b.Date)
	}
	pages := vocabField(t, c, "leaf-range")
	e, ok := entryOf(boardOf(t, c, sourceOwner(court.ID)).Entries, "leaf")
	if !ok || e.Annotation.Need != citationformat.NeedNeeded || e.Annotation.MetElsewhere || len(e.Annotation.Alternatives) != 1 ||
		e.Annotation.Alternatives[0].Field == nil || !bytes.Equal(e.Annotation.Alternatives[0].Field.ID, pages.ID) {
		t.Errorf("report leaf entry = %+v, %v; want suggested, needed, unmet, alternative leaf-range", e.Annotation, ok)
	}
	if _, err := runSet(c, userID, court.ID, Input{FieldID: pages.ID, ValueText: "12-14"}); err != nil {
		t.Fatal(err)
	}
	if e, _ := entryOf(boardOf(t, c, sourceOwner(court.ID)).Entries, "leaf"); !e.Annotation.MetElsewhere {
		t.Errorf("report leaf entry with leaf-range = %+v, want met elsewhere", e.Annotation)
	}
	art := newLevelOwner(t, c, userID, tally, vocabkey.LevelArtifact)
	if ab := boardOf(t, c, art); ab.Date.Need != "" {
		t.Errorf("artifact board date %+v; want none", ab.Date)
	}
	if lb := boardOf(t, c, sourceOwner(plain.ID)); lb.Date.Need != "" {
		t.Errorf("ledger date %+v; want none", lb.Date)
	}

	// The built-in head path, held on the Source date: a type whose format
	// heads a chain with it.
	l := newLedger(t, c, userID)
	l.setFormats(t, c, userID, sourcetypes.Formats{Full: "{source.date|meta.leaf-range}."})
	pb := boardOf(t, c, sourceOwner(l.src.ID)).Date
	if pb.Need != citationformat.NeedNeeded || pb.MetElsewhere || len(pb.Alternatives) != 1 ||
		pb.Alternatives[0].Field == nil || !bytes.Equal(pb.Alternatives[0].Field.ID, pages.ID) {
		t.Errorf("built-in head date = %+v, want needed, unmet, one alternative leaf-range", pb)
	}
	if _, err := runSet(c, userID, l.src.ID, Input{FieldID: pages.ID, ValueText: "12-14"}); err != nil {
		t.Fatal(err)
	}
	if got := boardOf(t, c, sourceOwner(l.src.ID)).Date; !got.MetElsewhere {
		t.Errorf("built-in head date with leaf-range = %+v, want met elsewhere", got)
	}
}

// sourcetypesLedger is a Source of a new type with no formats.
func sourcetypesLedger(t *testing.T, c *database.Catalog, userID []byte) sources.Source {
	t.Helper()
	ty, _, err := writes.Run(c, writes.Op{Action: "create_source_type", UserID: userID},
		func(tx *database.Tx) (sourcetypes.Type, []rowchange.Change, error) {
			return sourcetypes.Create(tx, sourcetypes.CreateInput{Label: "Ledger"})
		})
	if err != nil {
		t.Fatal(err)
	}
	return newSource(t, c, userID, ty.ID, "Ledger")
}

// TestListWorkspacesAnnotationsScale reads a tally Source with 60 Artifacts and
// 60 graphs in one call: every board comes back annotated.
func TestListWorkspacesAnnotationsScale(t *testing.T) {
	c, userID := vocabWorld(t)
	src := newSource(t, c, userID, newTally(t, c, userID, "Tally").ID, "1900 tally")
	if _, err := runSet(c, userID, src.ID, Input{FieldID: vocabField(t, c, "url").ID, ValueText: "https://example.org/census"}); err != nil {
		t.Fatal(err)
	}
	owners := []Owner{sourceOwner(src.ID)}
	for i := 0; i < 60; i++ {
		owners = append(owners, newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact))
	}
	for i := 0; i < 60; i++ {
		owners = append(owners, newLevelOwner(t, c, userID, src, vocabkey.LevelGraph))
	}
	boards, err := ListWorkspaces(c, owners)
	if err != nil {
		t.Fatal(err)
	}
	if len(boards) != 121 {
		t.Fatalf("%d boards, want 121", len(boards))
	}
	key := map[vocabkey.Level]string{vocabkey.LevelSource: "jurisdiction", vocabkey.LevelArtifact: "url", vocabkey.LevelGraph: "item"}
	want := map[vocabkey.Level]citationformat.Need{
		vocabkey.LevelSource: citationformat.NeedNeeded, vocabkey.LevelArtifact: citationformat.NeedUsed, vocabkey.LevelGraph: citationformat.NeedUsed,
	}
	for i, o := range owners {
		e, ok := entryOf(boards[i].Entries, key[o.Level])
		if !ok || e.Annotation.Need != want[o.Level] {
			t.Fatalf("board %d (%s) %s = %+v, %v; want %q", i, o.Level, key[o.Level], e.Annotation, ok, want[o.Level])
		}
		if o.Level == vocabkey.LevelSource {
			continue
		}
		u, ok := entryOf(boards[i].Entries, "url")
		if !ok || u.Inherited == nil || u.Inherited.ValueText != "https://example.org/census" || u.Inherited.Owner.Level != vocabkey.LevelSource {
			t.Fatalf("board %d (%s) url = %+v, %v; want the Source's value inherited", i, o.Level, u, ok)
		}
	}
}

// BenchmarkListWorkspacesScale reads 121 boards of a Source whose type suggests
// 16 fields, each valued on the Source: every Artifact and graph board carries
// the 16 inherited values.
func BenchmarkListWorkspacesScale(b *testing.B) {
	c, userID := emptyWorld(b)
	var keys []string
	for i := range 16 {
		f, err := runFieldCreate(c, "Field "+strconv.Itoa(i+1), metadatafields.DataTypeText, "")
		if err != nil {
			b.Fatal(err)
		}
		keys = append(keys, f.Key)
	}
	ty := testType(b, c, userID, "Wide", wideFormats(keys), keys...)
	src := newSource(b, c, userID, ty.ID, "1900 tally")
	suggested, err := sourcevocab.ListSuggestions(c, ty.ID)
	if err != nil {
		b.Fatal(err)
	}
	for _, s := range suggested {
		if _, err := runSet(c, userID, src.ID, Input{FieldID: s.Field.ID, ValueText: "https://example.org/" + s.Field.Key}); err != nil {
			b.Fatal(err)
		}
	}
	owners := []Owner{sourceOwner(src.ID)}
	for i := 0; i < 60; i++ {
		owners = append(owners, newLevelOwner(b, c, userID, src, vocabkey.LevelArtifact))
	}
	for i := 0; i < 60; i++ {
		owners = append(owners, newLevelOwner(b, c, userID, src, vocabkey.LevelGraph))
	}
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if _, err := ListWorkspaces(c, owners); err != nil {
			b.Fatal(err)
		}
	}
}

// TestEveryBoardOffersTheTypeList: a type suggests each field once, so the
// Source, an Artifact and an Evidence graph of it offer the same entries, and a
// dismissal hides a field on that owner only.
func TestEveryBoardOffersTheTypeList(t *testing.T) {
	c, userID, _, doc, _, _, f2 := applyWorld(t)
	ty, _, err := writes.Run(c, writes.Op{Action: "create_source_type", UserID: userID},
		func(tx *database.Tx) (sourcetypes.Type, []rowchange.Change, error) {
			return sourcetypes.Create(tx, sourcetypes.CreateInput{Label: "Parish list"})
		})
	if err != nil {
		t.Fatal(err)
	}
	for _, f := range []metadatafields.Field{doc, f2} {
		if err := sourcevocabtest.Append(c, ty.ID, f.ID); err != nil {
			t.Fatal(err)
		}
	}
	src := newSource(t, c, userID, ty.ID, "Parish register")
	art := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
	gr := newLevelOwner(t, c, userID, src, vocabkey.LevelGraph)
	s := sourceOwner(src.ID)

	suggestedKeys := func(o Owner) []string {
		var keys []string
		for _, e := range boardOf(t, c, o).Entries {
			if e.Suggested {
				keys = append(keys, e.Field.Key)
			}
		}
		return keys
	}
	want := []string{doc.Key, f2.Key}
	for _, o := range []Owner{s, art, gr} {
		if got := suggestedKeys(o); !slices.Equal(got, want) {
			t.Fatalf("%s board suggests %v, want %v", o.Level, got, want)
		}
	}

	if _, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return DismissSuggestion(tx, userID, art, f2.ID)
	}); err != nil {
		t.Fatal(err)
	}
	if got := suggestedKeys(art); !slices.Equal(got, []string{doc.Key}) {
		t.Fatalf("Artifact board after the dismissal suggests %v, want only %s", got, doc.Key)
	}
	for _, o := range []Owner{s, gr} {
		if got := suggestedKeys(o); !slices.Equal(got, want) {
			t.Fatalf("%s board after an Artifact dismissal suggests %v, want %v", o.Level, got, want)
		}
	}
}

// TestListWorkspacesInherited: each entry a board emits carries the value its
// owner inherits from the Source and says whether the board keeps it with no
// value of its own; the Source's own board inherits nothing.
func TestListWorkspacesInherited(t *testing.T) {
	c, userID := vocabWorld(t)
	// The type reads the provider and the publisher, and suggests the
	// provider, the line number and the schedule.
	census := testType(t, c, userID, "Tally", sourcetypes.Formats{Full: "{meta.provider}, {meta.publisher}"}, "provider", "line-number", "schedule")
	src := newSource(t, c, userID, census.ID, "1880 tally, Calder County")
	for key, text := range map[string]string{"provider": "Ancestry", "publisher": "Ashby Press", "column": "4"} {
		if _, err := runSet(c, userID, src.ID, Input{FieldID: vocabField(t, c, key).ID, ValueText: text}); err != nil {
			t.Fatal(err)
		}
	}
	art := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
	gr := newLevelOwner(t, c, userID, src, vocabkey.LevelGraph)

	entry := func(o Owner, key string) (WorkspaceEntry, bool) {
		return entryOf(boardOf(t, c, o).Entries, key)
	}
	inheritedText := func(e WorkspaceEntry) string {
		if e.Inherited == nil {
			return "<none>"
		}
		return e.Inherited.ValueText + "@" + string(e.Inherited.Owner.Level)
	}

	t.Run("no value of its own", func(t *testing.T) {
		for _, o := range []Owner{art, gr} {
			e, ok := entry(o, "provider")
			if !ok || e.Value != nil || inheritedText(e) != "Ancestry@source" || !e.StaysWithoutValue {
				t.Fatalf("%s provider = %+v, %v (inherited %s)", o.Level, e, ok, inheritedText(e))
			}
		}
	})
	t.Run("a needed unsuggested head met by the Source", func(t *testing.T) {
		e, ok := entry(art, "publisher")
		if !ok || e.Suggested || inheritedText(e) != "Ashby Press@source" || !e.Annotation.MetElsewhere || !e.StaysWithoutValue {
			t.Fatalf("publisher = %+v, %v (inherited %s)", e, ok, inheritedText(e))
		}
	})
	t.Run("a Source extra no format reads adds no entry", func(t *testing.T) {
		if e, ok := entry(art, "column"); ok {
			t.Fatalf("the Artifact board holds column: %+v", e)
		}
	})
	t.Run("the Source's board inherits nothing", func(t *testing.T) {
		for _, e := range boardOf(t, c, sourceOwner(src.ID)).Entries {
			if e.Inherited != nil {
				t.Fatalf("Source entry %s inherits %s", e.Field.Key, inheritedText(e))
			}
		}
	})
	t.Run("own values", func(t *testing.T) {
		for key, text := range map[string]string{"provider": "FamilySearch", "publisher": "Calder Press", "line-number": "14", "column": "7"} {
			if _, _, err := runSetOwner(c, userID, art, Input{FieldID: vocabField(t, c, key).ID, ValueText: text}); err != nil {
				t.Fatal(err)
			}
		}
		for key, want := range map[string]struct {
			value, inherited string
			stays            bool
		}{
			"provider":    {"FamilySearch", "Ancestry@source", true},
			"publisher":   {"Calder Press", "Ashby Press@source", true},
			"line-number": {"14", "<none>", true},
			"column":      {"7", "4@source", false},
		} {
			e, ok := entry(art, key)
			if !ok || e.Value == nil || e.Value.ValueText != want.value || inheritedText(e) != want.inherited || e.StaysWithoutValue != want.stays {
				t.Fatalf("%s = %+v, %v (inherited %s), want %+v", key, e, ok, inheritedText(e), want)
			}
		}
	})
	t.Run("a dismissed suggestion stays hidden though the Source holds a value", func(t *testing.T) {
		d := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
		schedule := vocabField(t, c, "schedule")
		if _, err := runSet(c, userID, src.ID, Input{FieldID: schedule.ID, ValueText: "Population"}); err != nil {
			t.Fatal(err)
		}
		if err := runDismissOwner(c, userID, d, schedule.ID); err != nil {
			t.Fatal(err)
		}
		if e, ok := entry(d, "schedule"); ok {
			t.Fatalf("a dismissed schedule is on the board: %+v", e)
		}
	})
	t.Run("marks", func(t *testing.T) {
		volume := testType(t, c, userID, "Volume", sourcetypes.Formats{}, "publisher", "publication-place")
		book := newSource(t, c, userID, volume.ID, "History of Calder County")
		if _, err := runSet(c, userID, book.ID, Input{FieldID: vocabField(t, c, "publisher").ID, Mark: valuemark.Mark{Unknown: true}}); err != nil {
			t.Fatal(err)
		}
		if _, err := runSet(c, userID, book.ID, Input{FieldID: vocabField(t, c, "publication-place").ID, ValueText: "Calder County", Mark: valuemark.Mark{Supplied: true}}); err != nil {
			t.Fatal(err)
		}
		a := newLevelOwner(t, c, userID, book, vocabkey.LevelArtifact)
		if e, _ := entry(a, "publisher"); e.Inherited == nil || !e.Inherited.Mark.Unknown {
			t.Fatalf("publisher inherited %+v, want marked unknown", e.Inherited)
		}
		if e, _ := entry(a, "publication-place"); e.Inherited == nil || !e.Inherited.Mark.Supplied || e.Inherited.ValueText != "Calder County" {
			t.Fatalf("publication-place inherited %+v, want supplied", e.Inherited)
		}
	})
}

// TestListDraftWorkspaceInherited: the draft board of an Artifact or a graph
// not yet made carries the Source's values as inherited.
func TestListDraftWorkspaceInherited(t *testing.T) {
	c, userID := vocabWorld(t)
	src := newSource(t, c, userID, testType(t, c, userID, "Tally", sourcetypes.Formats{}, "provider").ID, "1880 tally, Calder County")
	if _, err := runSet(c, userID, src.ID, Input{FieldID: vocabField(t, c, "provider").ID, ValueText: "Ancestry"}); err != nil {
		t.Fatal(err)
	}
	for _, level := range []vocabkey.Level{vocabkey.LevelArtifact, vocabkey.LevelGraph} {
		board, err := ListDraftWorkspace(c, DraftBoard{Level: level, Parents: []Owner{sourceOwner(src.ID)}})
		if err != nil {
			t.Fatal(err)
		}
		e, ok := entryOf(board.Entries, "provider")
		if !ok || e.Value != nil || e.Inherited == nil || e.Inherited.ValueText != "Ancestry" || !e.StaysWithoutValue {
			t.Fatalf("%s draft provider = %+v, %v", level, e, ok)
		}
	}
}

// TestListWorkspacesListBelow: an entry with a value of its own is flagged when
// the list form reads its field and the Source gives it no answer.
func TestListWorkspacesListBelow(t *testing.T) {
	c, userID := vocabWorld(t)
	typ := testType(t, c, userID, "Tally", sourcetypes.Formats{
		List: "{meta.jurisdiction}[, {meta.schedule}]. {meta.author-sort|meta.author}.",
		Full: "{meta.line-number}.",
	}, "jurisdiction", "schedule", "line-number", "author", "author-sort")
	n := 0
	// fixture is a fresh Source of the type with its Artifact, graph and Citation.
	fixture := func() (src sources.Source, a, g, cit Owner) {
		n++
		src = newSource(t, c, userID, typ.ID, "Tally "+strconv.Itoa(n))
		a, g, cit = newCitationOwners(t, c, userID, src)
		return src, a, g, cit
	}
	set := func(o Owner, key, text string, mark valuemark.Mark) {
		t.Helper()
		if _, _, err := runSetOwner(c, userID, o, Input{FieldID: vocabField(t, c, key).ID, ValueText: text, Mark: mark}); err != nil {
			t.Fatal(err)
		}
	}
	below := func(o Owner, key string) bool {
		t.Helper()
		e, ok := entryOf(boardOf(t, c, o).Entries, key)
		if !ok {
			t.Fatalf("%s board has no %s entry", o.Level, key)
		}
		return e.ListBelow
	}
	none := valuemark.Mark{}

	t.Run("the Source holds none", func(t *testing.T) {
		_, a, _, _ := fixture()
		set(a, "jurisdiction", "Kansas. Calder County", none)
		if !below(a, "jurisdiction") {
			t.Fatal("not flagged")
		}
	})
	t.Run("the Source holds a value", func(t *testing.T) {
		src, a, _, _ := fixture()
		set(a, "jurisdiction", "Kansas. Calder County", none)
		set(sourceOwner(src.ID), "jurisdiction", "Kansas", none)
		if below(a, "jurisdiction") {
			t.Fatal("flagged")
		}
	})
	t.Run("the Source's value is marked unknown", func(t *testing.T) {
		src, a, _, _ := fixture()
		set(a, "jurisdiction", "Kansas. Calder County", none)
		set(sourceOwner(src.ID), "jurisdiction", "", valuemark.Mark{Unknown: true})
		if below(a, "jurisdiction") {
			t.Fatal("flagged")
		}
	})
	t.Run("a field the list form does not read", func(t *testing.T) {
		_, a, _, _ := fixture()
		set(a, "line-number", "14", none)
		if below(a, "line-number") {
			t.Fatal("flagged")
		}
	})
	t.Run("read inside a group, on a graph", func(t *testing.T) {
		_, _, g, _ := fixture()
		set(g, "schedule", "Population", none)
		if !below(g, "schedule") {
			t.Fatal("not flagged")
		}
	})
	t.Run("a Citation and its Artifact", func(t *testing.T) {
		_, a, _, cit := fixture()
		set(a, "jurisdiction", "Kansas. Calder County", none)
		set(cit, "jurisdiction", "Kansas", none)
		if !below(a, "jurisdiction") || !below(cit, "jurisdiction") {
			t.Fatal("not flagged on both")
		}
	})
	t.Run("an entry that only inherits", func(t *testing.T) {
		_, a, _, cit := fixture()
		set(a, "jurisdiction", "Kansas. Calder County", none)
		if below(cit, "jurisdiction") {
			t.Fatal("Citation flagged for an inherited value")
		}
		_, empty, _, _ := fixture()
		if below(empty, "jurisdiction") {
			t.Fatal("empty entry flagged")
		}
	})
	t.Run("the Source's board", func(t *testing.T) {
		src, _, _, _ := fixture()
		set(sourceOwner(src.ID), "jurisdiction", "Kansas", none)
		set(sourceOwner(src.ID), "schedule", "Population", none)
		for _, e := range boardOf(t, c, sourceOwner(src.ID)).Entries {
			if e.ListBelow {
				t.Fatalf("Source entry %s flagged", e.Field.Key)
			}
		}
	})
	t.Run("a chain: the Source's first option stands, the later option is flagged", func(t *testing.T) {
		src, a, _, _ := fixture()
		set(sourceOwner(src.ID), "author", "Ashby", none)
		set(a, "author", "Ashby Press", none)
		set(a, "author-sort", "Ashby", none)
		if !below(a, "author-sort") || below(a, "author") {
			t.Fatalf("author-sort %v, author %v", below(a, "author-sort"), below(a, "author"))
		}
	})
	t.Run("the flag adds no need below the Source", func(t *testing.T) {
		_, a, _, _ := fixture()
		set(a, "jurisdiction", "Kansas. Calder County", none)
		e, _ := entryOf(boardOf(t, c, a).Entries, "jurisdiction")
		if e.Annotation.Need != "" {
			t.Fatalf("annotation = %+v", e.Annotation)
		}
	})
}

// TestListDraftWorkspaceListBelow: a draft board's flag follows its draft.
func TestListDraftWorkspaceListBelow(t *testing.T) {
	c, userID := vocabWorld(t)
	typ := testType(t, c, userID, "Tally", sourcetypes.Formats{List: "{meta.jurisdiction}."}, "jurisdiction")
	src := newSource(t, c, userID, typ.ID, "Tally")
	jurisdiction := vocabField(t, c, "jurisdiction")
	draft := &Draft{Values: []Input{{FieldID: jurisdiction.ID, ValueText: "Kansas"}}}

	board, err := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelArtifact, Parents: []Owner{sourceOwner(src.ID)}, Draft: draft})
	if err != nil {
		t.Fatal(err)
	}
	if e, ok := entryOf(board.Entries, "jurisdiction"); !ok || !e.ListBelow {
		t.Fatalf("Artifact draft jurisdiction = %+v, %v", e, ok)
	}
	board, err = ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: typ.ID}, Draft: draft})
	if err != nil {
		t.Fatal(err)
	}
	if e, ok := entryOf(board.Entries, "jurisdiction"); !ok || e.ListBelow {
		t.Fatalf("Source draft jurisdiction = %+v, %v", e, ok)
	}
}

// newCitationOwners makes an Artifact on the Source, a graph linked to it and a
// Citation on both.
func newCitationOwners(t testing.TB, c *database.Catalog, userID []byte, src sources.Source) (artifact, graph, citation Owner) {
	t.Helper()
	a, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Page"})
	if err != nil {
		t.Fatal(err)
	}
	g := evidencegraphstest.Create(t, c, userID, src.ID, "Household", a.ID)
	cit, err := citationstest.Create(c, userID, citations.CreateInput{ArtifactID: a.ID, GraphID: g.ID})
	if err != nil {
		t.Fatal(err)
	}
	return Owner{Level: vocabkey.LevelArtifact, ID: a.ID}, Owner{Level: vocabkey.LevelGraph, ID: g.ID}, Owner{Level: vocabkey.LevelCitation, ID: cit.ID}
}

// TestListWorkspacesAncestors: a Citation's board reads its graph, Artifact and
// Source, nearest first; an Artifact's and a graph's read the Source only.
func TestListWorkspacesAncestors(t *testing.T) {
	c, userID := vocabWorld(t)
	l := newLedger(t, c, userID)
	n := 0
	// fixture is a fresh Source of the ledger type with its Artifact, graph and Citation.
	fixture := func(t *testing.T) (src sources.Source, a, g, cit Owner) {
		t.Helper()
		n++
		src = newSource(t, c, userID, l.typeID, "Ledger "+strconv.Itoa(n+1))
		a, g, cit = newCitationOwners(t, c, userID, src)
		return src, a, g, cit
	}
	set := func(t *testing.T, o Owner, in Input) {
		t.Helper()
		in.FieldID = l.line.ID
		if _, _, err := runSetOwner(c, userID, o, in); err != nil {
			t.Fatal(err)
		}
	}
	unknown := Input{Mark: valuemark.Mark{Unknown: true}}
	lineOn := func(t *testing.T, b Board) WorkspaceEntry {
		t.Helper()
		e, ok := entryOf(b.Entries, "line-number")
		if !ok {
			t.Fatalf("no line-number entry")
		}
		return e
	}

	tests := []struct {
		name                         string
		graph, artifact, source, own *Input
		met                          bool
		inherited                    string // "" for none
		from                         vocabkey.Level
		unknown                      bool // the inherited row is marked unknown
	}{
		{"AC-1.1 the graph holds it", &Input{ValueText: "7"}, nil, nil, nil, true, "7", vocabkey.LevelGraph, false},
		{"AC-1.2 only the Artifact holds it", nil, &Input{ValueText: "9"}, nil, nil, true, "9", vocabkey.LevelArtifact, false},
		{"AC-1.3 only the Source holds it", nil, nil, &Input{ValueText: "14"}, nil, true, "14", vocabkey.LevelSource, false},
		{"AC-1.4 graph before Artifact before Source", &Input{ValueText: "7"}, &Input{ValueText: "9"}, &Input{ValueText: "14"}, nil, true, "7", vocabkey.LevelGraph, false},
		{"AC-1.5 an unknown at the graph stops the walk", &unknown, &Input{ValueText: "9"}, nil, nil, true, "", vocabkey.LevelGraph, true},
		{"AC-1.6 no level holds it", nil, nil, nil, nil, false, "", "", false},
		{"AC-1.7 the Citation's own value is not elsewhere", &Input{ValueText: "7"}, nil, nil, &Input{ValueText: "3"}, true, "7", vocabkey.LevelGraph, false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			src, a, g, cit := fixture(t)
			for _, h := range []struct {
				o  Owner
				in *Input
			}{{g, tc.graph}, {a, tc.artifact}, {sourceOwner(src.ID), tc.source}, {cit, tc.own}} {
				if h.in != nil {
					set(t, h.o, *h.in)
				}
			}
			e := lineOn(t, boardOf(t, c, cit))
			if e.Annotation.Need != citationformat.NeedNeeded || e.Annotation.MetElsewhere != tc.met {
				t.Errorf("annotation = %+v, want needed, met elsewhere %v", e.Annotation, tc.met)
			}
			switch {
			case tc.inherited == "" && !tc.unknown:
				if e.Inherited != nil {
					t.Errorf("inherited = %+v, want none", e.Inherited)
				}
			default:
				if e.Inherited == nil || e.Inherited.ValueText != tc.inherited || e.Inherited.Owner.Level != tc.from || e.Inherited.Mark.Unknown != tc.unknown {
					t.Errorf("inherited = %+v, want %q at %s (unknown %v)", e.Inherited, tc.inherited, tc.from, tc.unknown)
				}
			}
			if tc.own != nil {
				if e.Value == nil || e.Value.ValueText != tc.own.ValueText {
					t.Errorf("own value = %+v, want %q", e.Value, tc.own.ValueText)
				}
			} else if e.Value != nil {
				t.Errorf("own value = %+v, want none", e.Value)
			}
		})
	}

	t.Run("AC-1.8 an Artifact's and a graph's board read the Source only", func(t *testing.T) {
		_, a, g, _ := fixture(t)
		set(t, g, Input{ValueText: "7"})
		ea := lineOn(t, boardOf(t, c, a))
		if ea.Inherited != nil || ea.Annotation.MetElsewhere {
			t.Errorf("Artifact line-number = inherited %+v, met %v; want none, not met", ea.Inherited, ea.Annotation.MetElsewhere)
		}
		eg := lineOn(t, boardOf(t, c, g))
		if eg.Value == nil || eg.Value.ValueText != "7" || eg.Inherited != nil {
			t.Errorf("graph line-number = value %+v, inherited %+v; want 7, none", eg.Value, eg.Inherited)
		}
	})

	t.Run("AC-1.9 an owner and its ancestors in one call read each once", func(t *testing.T) {
		src, a, g, cit := fixture(t)
		set(t, g, Input{ValueText: "7"})
		owners := []Owner{g, cit, sourceOwner(src.ID), a}
		got, err := ListWorkspaces(c, owners)
		if err != nil {
			t.Fatal(err)
		}
		for i, o := range owners {
			if want := boardOf(t, c, o); !reflect.DeepEqual(got[i], want) {
				t.Errorf("%s board in one call differs from its own read:\n got %+v\nwant %+v", o.Level, got[i], want)
			}
		}
		valued := 0
		for _, e := range got[0].Entries {
			if e.Value != nil {
				valued++
			}
		}
		if valued != 1 {
			t.Errorf("graph board has %d valued entries, want 1", valued)
		}
	})
}

// TestListWorkspacesCitationsPerf: the boards of 60 Citations of one Artifact
// and graph cost the SELECTs of one, and read inside the budget.
func TestListWorkspacesCitationsPerf(t *testing.T) {
	c, userID := vocabWorld(t)
	var keys []string
	for _, label := range vocabLabels {
		keys = append(keys, slug.Kebab(label))
	}
	src := newSource(t, c, userID, testType(t, c, userID, "Wide", wideFormats(keys), keys...).ID, "1900 tally")
	a, g, first := newCitationOwners(t, c, userID, src)
	set := func(o Owner, key, text string) {
		t.Helper()
		if _, _, err := runSetOwner(c, userID, o, Input{FieldID: vocabField(t, c, key).ID, ValueText: text}); err != nil {
			t.Fatal(err)
		}
	}
	set(sourceOwner(src.ID), "provider", "Ancestry")
	set(a, "url", "https://example.org/census")
	set(g, "item", "12")
	citationsOf := []Owner{first}
	for i := 1; i < 60; i++ {
		cit, err := citationstest.Create(c, userID, citations.CreateInput{ArtifactID: a.ID, GraphID: g.ID})
		if err != nil {
			t.Fatal(err)
		}
		citationsOf = append(citationsOf, Owner{Level: vocabkey.LevelCitation, ID: cit.ID})
	}
	read := func(owners []Owner) []Board {
		boards, err := ListWorkspaces(c, owners)
		if err != nil {
			t.Fatal(err)
		}
		return boards
	}
	selects := databasetest.CountSelects(t, c)
	read(citationsOf[:1]) // warms the catalog
	selects.Reset()
	read(citationsOf[:1])
	one := selects.N()
	selects.Reset()
	boards := read(citationsOf)
	if n := selects.N(); n != one {
		t.Errorf("%d SELECTs for 60 Citations, %d for one; want equal", n, one)
	}
	for i, b := range boards {
		e, ok := entryOf(b.Entries, "provider")
		if !ok || e.Inherited == nil || e.Inherited.ValueText != "Ancestry" || e.Inherited.Owner.Level != vocabkey.LevelSource {
			t.Fatalf("board %d provider = %+v, %v; want the Source's inherited", i, e, ok)
		}
	}
	// Budget: 2.5 x the median of 1.3 ms (idle Mac, 2026-12-07), rounded up to 10 ms.
	perftest.Within(t, "60 Citation boards", 10*time.Millisecond, perftest.Timed{Run: func() { read(citationsOf) }, Warm: true})
}

// TestListDraftWorkspaceParents: a draft board names its parents, any order,
// and equals the saved board of an owner holding nothing under them.
func TestListDraftWorkspaceParents(t *testing.T) {
	c, userID := vocabWorld(t)
	l := newLedger(t, c, userID)
	src := newSource(t, c, userID, l.typeID, "Ledger 2")
	a, g, cit := newCitationOwners(t, c, userID, src)
	if _, _, err := runSetOwner(c, userID, g, Input{FieldID: l.line.ID, ValueText: "7"}); err != nil {
		t.Fatal(err)
	}
	other := newSource(t, c, userID, l.typeID, "Ledger 3")
	otherA, _, _ := newCitationOwners(t, c, userID, other)
	srcOwner := sourceOwner(src.ID)
	noArtifact := Owner{Level: vocabkey.LevelArtifact, ID: bytes.Repeat([]byte{0xAB}, 16)}

	t.Run("AC-3.1 a Citation's draft equals the saved board of one holding nothing", func(t *testing.T) {
		saved := boardOf(t, c, cit).Entries
		for _, parents := range [][]Owner{{g, a}, {a, g}} {
			board, err := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelCitation, Parents: parents})
			if err != nil {
				t.Fatal(err)
			}
			got := board.Entries
			if len(got) != len(saved) {
				t.Fatalf("%d draft entries, want %d", len(got), len(saved))
			}
			e, _ := entryOf(got, "line-number")
			if e.Annotation.Need != citationformat.NeedNeeded || !e.Annotation.MetElsewhere || e.Inherited == nil ||
				e.Inherited.ValueText != "7" || e.Inherited.Owner.Level != vocabkey.LevelGraph {
				t.Errorf("line-number = %+v, inherited %+v; want needed, met, 7 from the graph", e.Annotation, e.Inherited)
			}
			for i := range got {
				d, s := got[i], saved[i]
				if d.Value != nil {
					t.Errorf("entry %s holds %+v, want empty", d.Field.Key, d.Value)
				}
				if !bytes.Equal(d.Field.ID, s.Field.ID) || d.Suggested != s.Suggested || !reflect.DeepEqual(d.Annotation, s.Annotation) ||
					!reflect.DeepEqual(d.Inherited, s.Inherited) || d.StaysWithoutValue != s.StaysWithoutValue {
					t.Errorf("entry %d: draft %+v, saved %+v", i, d, s)
				}
			}
		}
	})

	t.Run("AC-3.2 an Artifact's and a graph's draft read the Source", func(t *testing.T) {
		if _, err := runSet(c, userID, src.ID, Input{FieldID: l.line.ID, ValueText: "14"}); err != nil {
			t.Fatal(err)
		}
		for _, level := range []vocabkey.Level{vocabkey.LevelArtifact, vocabkey.LevelGraph} {
			board, err := ListDraftWorkspace(c, DraftBoard{Level: level, Parents: []Owner{srcOwner}})
			if err != nil {
				t.Fatal(err)
			}
			got := board.Entries
			if e, ok := entryOf(got, "line-number"); !ok || (e.Inherited == nil || e.Inherited.ValueText != "14" || e.Inherited.Owner.Level != vocabkey.LevelSource) {
				t.Errorf("%s draft line-number inherited %+v, want 14 from the Source", level, e.Inherited)
			}
		}
	})

	refusals := []struct {
		name    string
		level   vocabkey.Level
		parents []Owner
	}{
		{"AC-3.3 the graph alone", vocabkey.LevelCitation, []Owner{g}},
		{"AC-3.3 graph, Artifact and Source", vocabkey.LevelCitation, []Owner{g, a, srcOwner}},
		{"AC-3.3 the graph twice", vocabkey.LevelCitation, []Owner{g, g}},
		{"AC-3.3 parents of two Sources", vocabkey.LevelCitation, []Owner{g, otherA}},
		{"AC-3.3 an Artifact that does not exist", vocabkey.LevelCitation, []Owner{g, noArtifact}},
		{"AC-3.3 a 15-byte id", vocabkey.LevelCitation, []Owner{g, {Level: vocabkey.LevelArtifact, ID: a.ID[:15]}}},
		{"AC-3.3 no parents", vocabkey.LevelCitation, nil},
		{"AC-3.3 a graph and a Source", vocabkey.LevelCitation, []Owner{g, srcOwner}},
		{"AC-3.4 a Source draft with parents", vocabkey.LevelSource, []Owner{srcOwner}},
		{"AC-3.4 a Source draft with none", vocabkey.LevelSource, nil},
		{"AC-3.4 a page draft", "page", []Owner{srcOwner}},
		{"AC-3.4 an empty level", "", []Owner{srcOwner}},
	}
	for _, tc := range refusals {
		t.Run(tc.name, func(t *testing.T) {
			if _, err := ListDraftWorkspace(c, DraftBoard{Level: tc.level, Parents: tc.parents}); !errors.Is(err, ErrInvalid) {
				t.Fatalf("err = %v, want ErrInvalid", err)
			}
		})
	}
}

// normalizeDraft runs normalizeDraftTx in a read transaction.
func normalizeDraft(t *testing.T, c *database.Catalog, d Draft) (Draft, error) {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	return normalizeDraftTx(tx, d)
}

func TestNormalizeDraftTx(t *testing.T) {
	c, _, _, doc, link, _, _ := applyWorld(t)
	short := bytes.Repeat([]byte{1}, 15)
	missing := bytes.Repeat([]byte{0xCD}, 16)
	tests := []struct {
		name       string
		draft      Draft
		want       Draft
		wantErr    error
		wantParams []string
	}{
		{
			name:  "text is trimmed, a url is canonical",
			draft: Draft{Values: []Input{{FieldID: doc.ID, ValueText: "  No. 7 "}, {FieldID: link.ID, ValueText: "https://Example.org"}}},
			want:  Draft{Values: []Input{{FieldID: doc.ID, ValueText: "No. 7"}, {FieldID: link.ID, ValueText: "https://example.org"}}},
		},
		{name: "a repeated value id", draft: Draft{Values: []Input{{FieldID: doc.ID, ValueText: "a"}, {FieldID: doc.ID, ValueText: "b"}}}, wantErr: ErrInvalid},
		{name: "a repeated layout id", draft: Draft{Layout: []LayoutRow{{FieldID: doc.ID}, {FieldID: doc.ID, SortOrder: 1}}}, wantErr: ErrInvalid},
		{name: "a 15-byte id", draft: Draft{Values: []Input{{FieldID: short, ValueText: "a"}}}, wantErr: ErrInvalid},
		{name: "an unknown field", draft: Draft{Layout: []LayoutRow{{FieldID: missing}}}, wantErr: ErrInvalid},
		{
			name:       "a bad url names its field",
			draft:      Draft{Values: []Input{{FieldID: link.ID, ValueText: "not a url"}}},
			wantErr:    ErrInvalid,
			wantParams: []string{database.UUIDString(link.ID)},
		},
		{
			name:  "unknown with text settles to the text, unmarked",
			draft: Draft{Values: []Input{{FieldID: doc.ID, ValueText: "x", Mark: valuemark.Mark{Unknown: true}}}},
			want:  Draft{Values: []Input{{FieldID: doc.ID, ValueText: "x"}}},
		},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := normalizeDraft(t, c, tc.draft)
			if tc.wantErr != nil {
				if !errors.Is(err, tc.wantErr) {
					t.Fatalf("err = %v, want %v", err, tc.wantErr)
				}
				if tc.wantParams != nil && !slices.Equal(errParams(t, err), tc.wantParams) {
					t.Fatalf("params = %v, want %v", errParams(t, err), tc.wantParams)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got.Values, tc.want.Values) {
				t.Fatalf("values = %+v, want %+v", got.Values, tc.want.Values)
			}
		})
	}
}

func TestOverlay(t *testing.T) {
	id := func(b byte) []byte { return bytes.Repeat([]byte{b}, 16) }
	base := Draft{
		Values: []Input{{FieldID: id(1), ValueText: "base"}},
		Layout: []LayoutRow{{FieldID: id(1), SortOrder: 0}, {FieldID: id(2), SortOrder: 1, Dismissed: true}, {FieldID: id(3), SortOrder: 2}},
	}
	t.Run("nil over is base", func(t *testing.T) {
		if got := overlay(base, nil); !reflect.DeepEqual(got, base) {
			t.Fatalf("got %+v", got)
		}
	})
	t.Run("an empty over clears every value and keeps the layout", func(t *testing.T) {
		got := overlay(base, &Draft{})
		if len(got.Values) != 0 || !reflect.DeepEqual(got.Layout, base.Layout) {
			t.Fatalf("got %+v", got)
		}
	})
	t.Run("over's layout rows win, then base-only rows in base order", func(t *testing.T) {
		over := Draft{
			Values: []Input{{FieldID: id(4), ValueText: "new"}},
			Layout: []LayoutRow{{FieldID: id(4), SortOrder: 0}, {FieldID: id(2), SortOrder: 5, Dismissed: false}, {FieldID: id(1), SortOrder: 9, Dismissed: true}},
		}
		got := overlay(base, &over)
		want := []LayoutRow{
			{FieldID: id(4), SortOrder: 0},
			{FieldID: id(2), SortOrder: 5},
			{FieldID: id(1), SortOrder: 9, Dismissed: true},
			{FieldID: id(3), SortOrder: 2},
		}
		if !reflect.DeepEqual(got.Layout, want) {
			t.Fatalf("layout = %+v, want %+v", got.Layout, want)
		}
		if !reflect.DeepEqual(got.Values, over.Values) {
			t.Fatalf("values = %+v", got.Values)
		}
	})
}

// entryView is one board entry as two boards are compared: everything but the
// row ids and owners, which differ between a stored row and a draft row by
// design.
type entryView struct {
	FieldID           string
	HasValue          bool
	ValueText         string
	Mark              valuemark.Mark
	Suggested         bool
	StaysWithoutValue bool
	Need              citationformat.Need
	MetElsewhere      bool
	Alternatives      []string
	InheritedText     string
	InheritedLevel    vocabkey.Level
}

// boardView maps entries, in order, to what two boards are compared by.
func boardView(entries []WorkspaceEntry) []entryView {
	out := make([]entryView, len(entries))
	for i, e := range entries {
		v := entryView{
			FieldID:           database.UUIDString(e.Field.ID),
			HasValue:          e.Value != nil,
			Suggested:         e.Suggested,
			StaysWithoutValue: e.StaysWithoutValue,
			Need:              e.Annotation.Need,
			MetElsewhere:      e.Annotation.MetElsewhere,
		}
		if e.Value != nil {
			v.ValueText, v.Mark = e.Value.ValueText, e.Value.Mark
		}
		if e.Inherited != nil {
			v.InheritedText, v.InheritedLevel = e.Inherited.ValueText, e.Inherited.Owner.Level
		}
		for _, a := range e.Annotation.Alternatives {
			name := "builtin:" + a.Builtin
			if a.Field != nil {
				name = "field:" + database.UUIDString(a.Field.ID)
			}
			v.Alternatives = append(v.Alternatives, string(a.Level)+"/"+name)
		}
		out[i] = v
	}
	return out
}

// seededField is a seeded metadata field by key.
func seededField(t testing.TB, c *database.Catalog, key string) metadatafields.Field {
	t.Helper()
	return lookupField(t, c, key, vocabkey.OriginProvenencia)
}

// courtReport is a Source of the seeded Court report type.
func courtReport(t testing.TB, c *database.Catalog, userID []byte) sources.Source {
	t.Helper()
	ty, err := sourcetypes.Lookup(c, "court_report", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	return newSource(t, c, userID, ty.ID, "Marbury v. Madison")
}

func TestListDraftWorkspaceDraft(t *testing.T) {
	c, userID := seededWorld(t)
	src := courtReport(t, c, userID)
	artifact, graph, citation := newCitationOwners(t, c, userID, src)
	parents := []Owner{graph, artifact}
	pages := seededField(t, c, "page_range")
	volume := seededField(t, c, "volume")
	page := seededField(t, c, "page")
	read := func(t *testing.T, d *Draft) []WorkspaceEntry {
		t.Helper()
		board, err := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelCitation, Parents: parents, Draft: d})
		if err != nil {
			t.Fatal(err)
		}
		return board.Entries
	}

	t.Run("AC-1.1 a typed Pages meets Page", func(t *testing.T) {
		before := read(t, nil)
		if e, ok := entryOf(before, "page"); !ok || e.Annotation.Need != citationformat.NeedNeeded || e.Annotation.MetElsewhere {
			t.Fatalf("page without a draft = %+v, %v", e.Annotation, ok)
		}
		got := read(t, &Draft{Values: []Input{{FieldID: pages.ID, ValueText: "112–118"}}})
		e, ok := entryOf(got, "page")
		if !ok || e.Annotation.Need != citationformat.NeedNeeded || !e.Annotation.MetElsewhere {
			t.Fatalf("page = %+v, %v", e.Annotation, ok)
		}
		p, ok := entryOf(got, "page_range")
		if !ok || p.Value == nil || p.Value.ValueText != "112–118" {
			t.Fatalf("pages = %+v, %v", p, ok)
		}
	})
	t.Run("a draft's marks reach the board", func(t *testing.T) {
		got := read(t, &Draft{Values: []Input{
			{FieldID: volume.ID, Mark: valuemark.Mark{Unknown: true}},
			{FieldID: pages.ID, ValueText: "112–118", Mark: valuemark.Mark{Supplied: true}},
		}})
		v, ok := entryOf(got, "volume")
		if !ok || v.Value == nil || v.Value.Mark != (valuemark.Mark{Unknown: true}) {
			t.Fatalf("volume = %+v, %v", v.Value, ok)
		}
		p, ok := entryOf(got, "page_range")
		if !ok || p.Value == nil || p.Value.ValueText != "112–118" || p.Value.Mark != (valuemark.Mark{Supplied: true}) {
			t.Fatalf("pages = %+v, %v", p.Value, ok)
		}
	})
	t.Run("AC-1.4 a dismissed suggestion with no value goes", func(t *testing.T) {
		if e, ok := entryOf(read(t, nil), "volume"); !ok || !e.Suggested {
			t.Fatalf("volume without a draft = %+v, %v", e, ok)
		}
		got := read(t, &Draft{Layout: []LayoutRow{{FieldID: volume.ID, SortOrder: 0, Dismissed: true}}})
		if _, ok := entryOf(got, "volume"); ok {
			t.Fatal("volume still on the board")
		}
	})
	t.Run("AC-1.5 a dismissed needed field stays", func(t *testing.T) {
		got := read(t, &Draft{Layout: []LayoutRow{{FieldID: page.ID, SortOrder: 0, Dismissed: true}}})
		e, ok := entryOf(got, "page")
		if !ok || e.Annotation.Need != citationformat.NeedNeeded {
			t.Fatalf("page = %+v, %v", e.Annotation, ok)
		}
	})
	t.Run("refusals", func(t *testing.T) {
		artifactOwner, citOwner := artifact, citation
		missing := Owner{Level: vocabkey.LevelCitation, ID: bytes.Repeat([]byte{0xAB}, 16)}
		dup := &Draft{Values: []Input{{FieldID: pages.ID, ValueText: "1"}, {FieldID: pages.ID, ValueText: "2"}}}
		tests := []struct {
			name  string
			board DraftBoard
		}{
			{"owner with parents", DraftBoard{Level: vocabkey.LevelCitation, Owner: &citOwner, Parents: parents}},
			{"owner level differs", DraftBoard{Level: vocabkey.LevelGraph, Owner: &citOwner}},
			{"missing owner", DraftBoard{Level: vocabkey.LevelCitation, Owner: &missing}},
			{"no owner and no parents", DraftBoard{Level: vocabkey.LevelCitation, Draft: &Draft{}}},
			{"repeated value id", DraftBoard{Level: vocabkey.LevelCitation, Parents: parents, Draft: dup}},
			{"a draft naming no field", DraftBoard{Level: vocabkey.LevelArtifact, Owner: &artifactOwner, Draft: &Draft{Values: []Input{{FieldID: bytes.Repeat([]byte{0xCD}, 16), ValueText: "x"}}}}},
		}
		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				if _, err := ListDraftWorkspace(c, tc.board); !errors.Is(err, ErrInvalid) {
					t.Fatalf("err = %v, want ErrInvalid", err)
				}
			})
		}
	})
}

func TestListDraftWorkspaceOwner(t *testing.T) {
	c, userID := seededWorld(t)
	src := courtReport(t, c, userID)
	pages := seededField(t, c, "page_range")
	volume := seededField(t, c, "volume")
	if _, err := runSet(c, userID, src.ID, Input{FieldID: volume.ID, ValueText: "4"}); err != nil {
		t.Fatal(err)
	}
	owner := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
	if _, _, err := runSetOwner(c, userID, owner, Input{FieldID: pages.ID, ValueText: "12–14"}); err != nil {
		t.Fatal(err)
	}
	read := func(t *testing.T, d *Draft) []WorkspaceEntry {
		t.Helper()
		board, err := ListDraftWorkspace(c, DraftBoard{Level: owner.Level, Owner: &owner, Draft: d})
		if err != nil {
			t.Fatal(err)
		}
		return board.Entries
	}

	t.Run("AC-1.2 no draft is the saved board", func(t *testing.T) {
		saved, err := ListWorkspace(c, owner)
		if err != nil {
			t.Fatal(err)
		}
		got := read(t, nil)
		if !reflect.DeepEqual(boardView(got), boardView(saved)) {
			t.Fatalf("board = %+v, saved %+v", boardView(got), boardView(saved))
		}
		e, _ := entryOf(got, "page")
		p, _ := entryOf(got, "page_range")
		if e.Annotation.Need != citationformat.NeedNeeded || !e.Annotation.MetElsewhere || p.Value == nil || p.Value.ValueText != "12–14" {
			t.Fatalf("page %+v, pages %+v", e.Annotation, p.Value)
		}
	})
	t.Run("a stored owner's marks reach the board", func(t *testing.T) {
		marked := newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)
		if _, _, err := runSetOwner(c, userID, marked, Input{FieldID: volume.ID, Mark: valuemark.Mark{Unknown: true}}); err != nil {
			t.Fatal(err)
		}
		if _, _, err := runSetOwner(c, userID, marked, Input{FieldID: pages.ID, ValueText: "3", Mark: valuemark.Mark{Supplied: true}}); err != nil {
			t.Fatal(err)
		}
		board, err := ListDraftWorkspace(c, DraftBoard{Level: marked.Level, Owner: &marked})
		if err != nil {
			t.Fatal(err)
		}
		got := board.Entries
		v, ok := entryOf(got, "volume")
		if !ok || v.Value == nil || v.Value.Mark != (valuemark.Mark{Unknown: true}) {
			t.Fatalf("volume = %+v, %v", v.Value, ok)
		}
		p, ok := entryOf(got, "page_range")
		if !ok || p.Value == nil || p.Value.Mark != (valuemark.Mark{Supplied: true}) {
			t.Fatalf("pages = %+v, %v", p.Value, ok)
		}
	})
	t.Run("AC-1.3 an empty draft clears the values", func(t *testing.T) {
		got := read(t, &Draft{})
		e, _ := entryOf(got, "page")
		p, ok := entryOf(got, "page_range")
		if e.Annotation.Need != citationformat.NeedNeeded || e.Annotation.MetElsewhere || !ok || p.Value != nil {
			t.Fatalf("page %+v, pages %+v, %v", e.Annotation, p.Value, ok)
		}
		v, _ := entryOf(got, "volume")
		if v.Inherited == nil || v.Inherited.ValueText != "4" || v.Inherited.Owner.Level != vocabkey.LevelSource {
			t.Fatalf("volume inherited = %+v", v.Inherited)
		}
	})
	t.Run("AC-1.7 a draft of extras reads as the board after Apply", func(t *testing.T) {
		x1, err := runFieldCreate(c, "Extra one", metadatafields.DataTypeText, "")
		if err != nil {
			t.Fatal(err)
		}
		x2, err := runFieldCreate(c, "Extra two", metadatafields.DataTypeText, "")
		if err != nil {
			t.Fatal(err)
		}
		draft := Draft{Values: []Input{{FieldID: x2.ID, ValueText: "two"}, {FieldID: x1.ID, ValueText: "one"}}}
		got := read(t, &draft)
		if _, err := runApplyOwner(c, userID, owner, draft); err != nil {
			t.Fatal(err)
		}
		saved, err := ListWorkspace(c, owner)
		if err != nil {
			t.Fatal(err)
		}
		if !reflect.DeepEqual(boardView(got), boardView(saved)) {
			t.Fatalf("draft board %+v\nsaved board %+v", boardView(got), boardView(saved))
		}
	})
}

// fullDraft puts the field of every board entry and of every alternative in
// the draft, one layout row per entry, every other one dismissed (flip
// swaps which), so each type's draft is never empty.
func fullDraft(entries []WorkspaceEntry, text string, flip bool) Draft {
	var d Draft
	seen := map[string]struct{}{}
	add := func(f metadatafields.Field) {
		if _, dup := seen[string(f.ID)]; dup {
			return
		}
		seen[string(f.ID)] = struct{}{}
		v := text
		if f.DataType == metadatafields.DataTypeURL {
			v = "https://example.org/" + text
		}
		d.Values = append(d.Values, Input{FieldID: f.ID, ValueText: v})
	}
	for i, e := range entries {
		add(e.Field)
		for _, a := range e.Annotation.Alternatives {
			if a.Field != nil {
				add(*a.Field)
			}
		}
		d.Layout = append(d.Layout, LayoutRow{FieldID: e.Field.ID, SortOrder: i, Dismissed: (i%2 == 1) != flip})
	}
	return d
}

func TestDraftBoardMatchesApply(t *testing.T) {
	c, userID := seededWorld(t)
	types, err := sourcetypes.List(c)
	if err != nil {
		t.Fatal(err)
	}
	for _, ty := range types {
		if ty.Origin != vocabkey.OriginProvenencia {
			continue
		}
		t.Run(ty.Key, func(t *testing.T) {
			src := newSource(t, c, userID, ty.ID, "A "+ty.Label)
			artifact, graph, cit := newCitationOwners(t, c, userID, src)
			for _, owner := range []Owner{sourceOwner(src.ID), artifact, graph, cit} {
				for pass, flip := range []bool{false, true} {
					plain, err := ListDraftWorkspace(c, DraftBoard{Level: owner.Level, Owner: &owner})
					if err != nil {
						t.Fatal(err)
					}
					saved, err := ListWorkspace(c, owner)
					if err != nil {
						t.Fatal(err)
					}
					if !reflect.DeepEqual(boardView(plain.Entries), boardView(saved)) {
						t.Fatalf("%s pass %d: draft board without a draft %+v\nsaved board %+v", owner.Level, pass, boardView(plain.Entries), boardView(saved))
					}
					if owner.Level == vocabkey.LevelSource {
						if savedBoard := boardOf(t, c, owner); !reflect.DeepEqual(plain.Date, savedBoard.Date) {
							t.Fatalf("%s pass %d: draft board date %+v, saved %+v", owner.Level, pass, plain.Date, savedBoard.Date)
						}
					}
					draft := fullDraft(plain.Entries, []string{"x", "y"}[pass], flip)
					if len(draft.Values) == 0 || len(draft.Layout) == 0 {
						t.Fatalf("%s pass %d: empty draft", owner.Level, pass)
					}
					board, gotErr := ListDraftWorkspace(c, DraftBoard{Level: owner.Level, Owner: &owner, Draft: &draft})
					got := board.Entries
					_, applyErr := runApplyOwner(c, userID, owner, draft)
					if (gotErr == nil) != (applyErr == nil) {
						t.Fatalf("%s pass %d: draft read error %v, apply error %v", owner.Level, pass, gotErr, applyErr)
					}
					if applyErr != nil {
						continue
					}
					saved, err = ListWorkspace(c, owner)
					if err != nil {
						t.Fatal(err)
					}
					if !reflect.DeepEqual(boardView(got), boardView(saved)) {
						t.Fatalf("%s pass %d: draft board %+v\nsaved board %+v", owner.Level, pass, boardView(got), boardView(saved))
					}
				}
			}
		})
	}
}

func seededTypeOf(t testing.TB, c *database.Catalog, key string) sourcetypes.Type {
	t.Helper()
	ty, err := sourcetypes.Lookup(c, key, vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	return ty
}

func TestListDraftWorkspaceNewSource(t *testing.T) {
	c, userID := seededWorld(t)
	newspaper, book := seededTypeOf(t, c, "newspaper_item"), seededTypeOf(t, c, "book")
	publishedIn, page := seededField(t, c, "published_in"), seededField(t, c, "page")
	place := seededField(t, c, "publication_place")
	parish, err := runFieldCreate(c, "Parish", metadatafields.DataTypeText, "")
	if err != nil {
		t.Fatal(err)
	}
	if _, err := runFieldCreate(c, "Leaf", metadatafields.DataTypeText, ""); err != nil {
		t.Fatal(err)
	}
	original := newSource(t, c, userID, newspaper.ID, "Obituary")
	for _, in := range []Input{
		{FieldID: publishedIn.ID, ValueText: "Medicine Hat News"},
		{FieldID: page.ID, ValueText: "3"},
		{FieldID: parish.ID, ValueText: "St. John"},
	} {
		if _, err := runSet(c, userID, original.ID, in); err != nil {
			t.Fatal(err)
		}
	}
	if err := runDismissOwner(c, userID, sourceOwner(original.ID), place.ID); err != nil {
		t.Fatal(err)
	}
	read := func(t *testing.T, n NewSource, d *Draft) Board {
		t.Helper()
		got, err := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelSource, NewSource: &n, Draft: d})
		if err != nil {
			t.Fatal(err)
		}
		return got
	}
	y := 1890
	point := &datevalue.Value{Kind: datevalue.KindPoint, StartYear: &y}

	t.Run("AC-1.1 a seeded Book", func(t *testing.T) {
		got := read(t, NewSource{SourceTypeID: book.ID, SeedSourceID: original.ID}, nil)
		if e, ok := entryOf(got.Entries, "page"); !ok || e.Value == nil || e.Value.ValueText != "3" {
			t.Errorf("page = %+v, %v", e.Value, ok)
		}
		if e, ok := entryOf(got.Entries, "published_in"); !ok || e.Value == nil || e.Value.ValueText != "Medicine Hat News" || e.Suggested {
			t.Errorf("published_in = %+v suggested %v, %v", e.Value, e.Suggested, ok)
		}
		for _, key := range []string{"author", "publisher"} {
			if e, ok := entryOf(got.Entries, key); !ok || e.Value != nil || !e.Suggested {
				t.Errorf("%s = %+v suggested %v, %v; want suggested and empty", key, e.Value, e.Suggested, ok)
			}
		}
		if _, ok := entryOf(got.Entries, "publication_place"); ok {
			t.Error("a dismissed suggestion is on the board")
		}
		rank := map[string]int{}
		for _, l := range readOwnerDraft(t, c, sourceOwner(original.ID)).Layout {
			rank[string(l.FieldID)] = l.SortOrder
		}
		last, unlisted := -1, false
		for _, e := range got.Entries {
			r, listed := rank[string(e.Field.ID)]
			switch {
			case listed && unlisted:
				t.Errorf("%s has a layout row and follows an entry with none", e.Field.Key)
			case listed && r < last:
				t.Errorf("%s is out of the original's order", e.Field.Key)
			case listed:
				last = r
			default:
				unlisted = true
			}
		}
	})
	t.Run("AC-1.2 its own type is the original's saved board", func(t *testing.T) {
		got := read(t, NewSource{SourceTypeID: newspaper.ID, SeedSourceID: original.ID}, nil)
		saved := boardOf(t, c, sourceOwner(original.ID))
		if !reflect.DeepEqual(boardView(got.Entries), boardView(saved.Entries)) {
			t.Fatalf("board %+v\nsaved %+v", boardView(got.Entries), boardView(saved.Entries))
		}
		if !reflect.DeepEqual(got.Date, saved.Date) {
			t.Fatalf("date %+v, saved %+v", got.Date, saved.Date)
		}
	})
	t.Run("AC-1.3 a draft over the seed", func(t *testing.T) {
		got := read(t, NewSource{SourceTypeID: book.ID, SeedSourceID: original.ID},
			&Draft{Values: []Input{{FieldID: publishedIn.ID, ValueText: "Calgary Herald"}}})
		if e, ok := entryOf(got.Entries, "published_in"); !ok || e.Value == nil || e.Value.ValueText != "Calgary Herald" {
			t.Errorf("published_in = %+v, %v", e.Value, ok)
		}
		if e, ok := entryOf(got.Entries, "page"); !ok || e.Value != nil {
			t.Errorf("page = %+v, %v; want empty", e.Value, ok)
		}
		if _, ok := entryOf(got.Entries, "publication_place"); ok {
			t.Error("a draft undid a dismiss by omission")
		}
	})
	t.Run("a blank new Source", func(t *testing.T) {
		got := read(t, NewSource{SourceTypeID: book.ID}, nil)
		saved := boardOf(t, c, sourceOwner(newSource(t, c, userID, book.ID, "A book").ID))
		if !reflect.DeepEqual(boardView(got.Entries), boardView(saved.Entries)) {
			t.Fatalf("board %+v\nsaved %+v", boardView(got.Entries), boardView(saved.Entries))
		}
	})
	t.Run("an empty draft keeps the seed's layout", func(t *testing.T) {
		got := read(t, NewSource{SourceTypeID: book.ID, SeedSourceID: original.ID}, &Draft{})
		for _, e := range got.Entries {
			if e.Value != nil {
				t.Errorf("%s holds %+v, want nothing", e.Field.Key, e.Value)
			}
		}
		if _, ok := entryOf(got.Entries, "publication_place"); ok {
			t.Error("the seed's dismissed suggestion is on the board")
		}
	})
	t.Run("an extra stays", func(t *testing.T) {
		got := read(t, NewSource{SourceTypeID: book.ID, SeedSourceID: original.ID}, nil)
		if e, ok := entryOf(got.Entries, "parish"); !ok || e.Suggested || e.Value == nil || e.Value.ValueText != "St. John" {
			t.Errorf("parish = %+v suggested %v, %v", e.Value, e.Suggested, ok)
		}
	})
	t.Run("a needed dismissed field shows", func(t *testing.T) {
		got := read(t, NewSource{SourceTypeID: newspaper.ID},
			&Draft{Layout: []LayoutRow{{FieldID: publishedIn.ID, SortOrder: 0, Dismissed: true}}})
		if e, ok := entryOf(got.Entries, "published_in"); !ok || e.Annotation.Need != citationformat.NeedNeeded {
			t.Errorf("published_in = %+v, %v", e.Annotation, ok)
		}
	})
	t.Run("the date", func(t *testing.T) {
		if got := read(t, NewSource{SourceTypeID: newspaper.ID}, nil); got.Date.Need != citationformat.NeedNeeded {
			t.Errorf("AC-1.4 date = %+v, want needed", got.Date)
		}
		leafed := testType(t, c, userID, "Leafed", sourcetypes.Formats{Full: "{meta.leaf|source.date}."})
		for _, tc := range []struct {
			name string
			n    NewSource
			met  bool
		}{
			{"no date", NewSource{SourceTypeID: leafed.ID}, false},
			{"a point", NewSource{SourceTypeID: leafed.ID, Date: point}, true},
			{"unknown, no date", NewSource{SourceTypeID: leafed.ID, DateMark: valuemark.Mark{Unknown: true}}, true},
			{"supplied, no date", NewSource{SourceTypeID: leafed.ID, DateMark: valuemark.Mark{Supplied: true}}, false},
			{"a point with no year", NewSource{SourceTypeID: leafed.ID, Date: &datevalue.Value{Kind: datevalue.KindPoint}}, false},
		} {
			t.Run("AC-1.5 "+tc.name, func(t *testing.T) {
				got := read(t, tc.n, nil)
				e, ok := entryOf(got.Entries, "leaf")
				if !ok || e.Annotation.Need != citationformat.NeedNeeded || e.Annotation.MetElsewhere != tc.met {
					t.Fatalf("leaf = %+v, %v; want needed, met %v", e.Annotation, ok, tc.met)
				}
			})
		}
	})
	t.Run("AC-1.6 refusals", func(t *testing.T) {
		_, graph, _ := newCitationOwners(t, c, userID, original)
		artifact, _, _ := newCitationOwners(t, c, userID, original)
		missing := bytes.Repeat([]byte{0xEE}, 16)
		src := Owner{Level: vocabkey.LevelSource, ID: original.ID}
		tests := []struct {
			name  string
			board DraftBoard
		}{
			{"no type", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{}}},
			{"a short type id", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: []byte{1, 2, 3}}}},
			{"a missing type", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: missing}}},
			{"a seed with no type", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SeedSourceID: original.ID}}},
			{"a date with no type", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{Date: point}}},
			{"at a level with one above", DraftBoard{Level: vocabkey.LevelArtifact, NewSource: &NewSource{SourceTypeID: book.ID}}},
			{"with parents", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: book.ID}, Parents: []Owner{src}}},
			{"with an owner", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: book.ID}, Owner: &src}},
			{"a missing seed", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: book.ID, SeedSourceID: missing}}},
			{"an Artifact as the seed", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: book.ID, SeedSourceID: artifact.ID}}},
			{"a graph as the seed", DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: book.ID, SeedSourceID: graph.ID}}},
			{"neither a new Source nor an owner", DraftBoard{Level: vocabkey.LevelSource}},
		}
		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				if _, err := ListDraftWorkspace(c, tc.board); !errors.Is(err, ErrInvalid) {
					t.Fatalf("err = %v, want ErrInvalid", err)
				}
			})
		}
	})
}

func TestSeededDraftBoardMatchesCreate(t *testing.T) {
	c, userID := seededWorld(t)
	types, err := sourcetypes.List(c)
	if err != nil {
		t.Fatal(err)
	}
	original := newSource(t, c, userID, seededTypeOf(t, c, "newspaper_item").ID, "Obituary")
	for _, key := range []string{"published_in", "page", "column"} {
		if _, err := runSet(c, userID, original.ID, Input{FieldID: seededField(t, c, key).ID, ValueText: "v " + key}); err != nil {
			t.Fatal(err)
		}
	}
	if err := runDismissOwner(c, userID, sourceOwner(original.ID), seededField(t, c, "publication_place").ID); err != nil {
		t.Fatal(err)
	}
	y := 1890
	point := &datevalue.Value{Kind: datevalue.KindPoint, StartYear: &y}
	for _, ty := range types {
		if ty.Origin != vocabkey.OriginProvenencia {
			continue
		}
		t.Run(ty.Key, func(t *testing.T) {
			n := NewSource{SourceTypeID: ty.ID, SeedSourceID: original.ID, Date: point}
			plain, err := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelSource, NewSource: &n})
			if err != nil {
				t.Fatal(err)
			}
			for pass, flip := range []bool{false, true} {
				draft := fullDraft(plain.Entries, []string{"x", "y"}[pass], flip)
				if len(draft.Values) == 0 || len(draft.Layout) == 0 {
					t.Fatalf("pass %d: empty draft", pass)
				}
				read, readErr := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelSource, NewSource: &n, Draft: &draft})

				// What Copy writes: the original's metadata with the draft over it.
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				tx, err := db.Begin()
				if err != nil {
					t.Fatal(err)
				}
				held, err := ReadDraftTx(tx, sourceOwner(original.ID))
				if err != nil {
					t.Fatal(err)
				}
				laid, overErr := OverlayTx(tx, held, &draft)
				_ = tx.Rollback()
				copied := newSource(t, c, userID, ty.ID, "A copy as "+ty.Label)
				_, err = writes.RunChanges(c, writes.Op{Action: "update_source", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
					_, changes, err := sources.SetDate(tx, userID, copied.ID, point, valuemark.Mark{})
					return changes, err
				})
				if err != nil {
					t.Fatal(err)
				}
				var writeErr error
				if overErr == nil {
					_, writeErr = runCreateAll(c, userID, copied.ID, laid)
				} else {
					writeErr = overErr
				}
				if (readErr == nil) != (writeErr == nil) {
					t.Fatalf("pass %d: draft read error %v, write error %v", pass, readErr, writeErr)
				}
				if writeErr != nil {
					continue
				}
				saved := boardOf(t, c, sourceOwner(copied.ID))
				if !reflect.DeepEqual(boardView(read.Entries), boardView(saved.Entries)) {
					t.Fatalf("pass %d: seeded board %+v\nsaved board %+v", pass, boardView(read.Entries), boardView(saved.Entries))
				}
				if !reflect.DeepEqual(read.Date, saved.Date) {
					t.Fatalf("pass %d: seeded date %+v, saved %+v", pass, read.Date, saved.Date)
				}
			}
		})
	}
}

// pageLabelLocator is a Citation locator stored before S15-59, with a page_label
// alone: reads ignore the label, so the selector is no file page.
const pageLabelLocator = `{"version":1,"selectors":[{"type":"page","page_label":"14"}]}`

// citedOf is a Citation of src with the label and locator, and the Artifact and
// graph it sits on.
type citedOf struct {
	citation, artifact, graph Owner
}

func newCited(t testing.TB, c *database.Catalog, userID []byte, src sources.Source, label, locatorJSON string) citedOf {
	t.Helper()
	cit := newLevelOwner(t, c, userID, src, vocabkey.LevelCitation)
	db := dbtest.MustDB(t, c)
	if _, err := db.Exec(`UPDATE citations SET label = ?, locator_json = ? WHERE id = ?`, database.NullString(label), locatorJSON, cit.ID); err != nil {
		t.Fatal(err)
	}
	c.Graph().Drop()
	var artID, graphID []byte
	if err := db.QueryRow(`SELECT artifact_id, graph_id FROM citations WHERE id = ?`, cit.ID).Scan(&artID, &graphID); err != nil {
		t.Fatal(err)
	}
	return citedOf{
		citation: cit,
		artifact: Owner{Level: vocabkey.LevelArtifact, ID: artID},
		graph:    Owner{Level: vocabkey.LevelGraph, ID: graphID},
	}
}

// TestCitationBoardBuiltins: a Citation's board counts the Citation's label and
// image as answers, as its rendered citation does; the boards that hold no
// Citation do not.
func TestCitationBoardBuiltins(t *testing.T) {
	c, userID := vocabWorld(t)
	for _, format := range []struct{ name, full string }{
		{"label", "{meta.leaf|citation.label}."},
		{"image", "{meta.leaf|citation.image}."},
	} {
		ty := testType(t, c, userID, "Entry "+format.name, sourcetypes.Formats{Full: format.full}, "leaf")
		src := newSource(t, c, userID, ty.ID, "Entry book "+format.name)
		for _, set := range []bool{true, false} {
			label, loc := "", pageLabelLocator
			switch {
			case set && format.name == "label":
				label, loc = "Entry 12", citationstest.PageLocator
			case set:
				loc = citationstest.PageLocator
			case format.name == "image":
				label = "Entry 12"
			}
			cited := newCited(t, c, userID, src, label, loc)
			boards := map[string]func() Board{
				"saved Citation": func() Board { return boardOf(t, c, cited.citation) },
				"draft with Owner": func() Board {
					b, err := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelCitation, Owner: &cited.citation})
					if err != nil {
						t.Fatal(err)
					}
					return b
				},
				"Artifact": func() Board { return boardOf(t, c, cited.artifact) },
				"draft with Parents": func() Board {
					b, err := ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelCitation, Parents: []Owner{cited.graph, cited.artifact}})
					if err != nil {
						t.Fatal(err)
					}
					return b
				},
			}
			for name, board := range boards {
				t.Run(format.name+" set="+strconv.FormatBool(set)+" "+name, func(t *testing.T) {
					e, ok := entryOf(board().Entries, "leaf")
					if !ok || e.Annotation.Need != citationformat.NeedNeeded {
						t.Fatalf("leaf entry = %+v, %v; want needed", e.Annotation, ok)
					}
					want := set && (name == "saved Citation" || name == "draft with Owner")
					if e.Annotation.MetElsewhere != want {
						t.Errorf("MetElsewhere = %v, want %v", e.Annotation.MetElsewhere, want)
					}
					if want && (len(e.Annotation.Alternatives) != 1 || e.Annotation.Alternatives[0].Builtin != format.name || e.Annotation.Alternatives[0].Level != vocabkey.LevelCitation) {
						t.Errorf("alternatives = %+v, want citation.%s", e.Annotation.Alternatives, format.name)
					}
				})
			}
		}
	}
}

// TestSetRecordsLayoutRow is AC-2.1 to AC-2.5: the first value on a field
// records the layout row Set creates for it, and a field that has one, or
// already has a value, records the value alone.
func TestSetRecordsLayoutRow(t *testing.T) {
	layoutOf := func(t *testing.T, changes []rowchange.Change, entity string) rowchange.Change {
		t.Helper()
		for _, ch := range changes {
			if ch.EntityType == entity {
				return ch
			}
		}
		t.Fatalf("no %s change in %v", entity, dbtest.ChangeKinds(changes))
		return rowchange.Change{}
	}
	tests := []struct {
		name string
		run  func(t *testing.T)
	}{
		{"AC-2.1 the first value on a Source", func(t *testing.T) {
			c, userID, src, _, _, f1, _ := applyWorld(t)
			o := ownerOps{t: t, c: c, userID: userID, owner: sourceOwner(src.ID)}
			_, changes, err := o.set(Input{FieldID: f1.ID, ValueText: "Medicine Hat News"})
			if err != nil {
				t.Fatal(err)
			}
			if want := []string{"source_metadata create", "source_metadata_layout create"}; !slices.Equal(dbtest.ChangeKinds(changes), want) {
				t.Fatalf("changes %v want %v", dbtest.ChangeKinds(changes), want)
			}
			l := layoutOf(t, changes, "source_metadata_layout")
			if l.Fields["sort_order"].New != 0 || l.Fields["dismissed"].New != false {
				t.Fatalf("layout %+v", l.Fields)
			}
		}},
		{"AC-2.2 a second field takes the next place", func(t *testing.T) {
			c, userID, src, _, _, f1, f2 := applyWorld(t)
			o := ownerOps{t: t, c: c, userID: userID, owner: sourceOwner(src.ID)}
			if _, _, err := o.set(Input{FieldID: f1.ID, ValueText: "A"}); err != nil {
				t.Fatal(err)
			}
			_, changes, err := o.set(Input{FieldID: f2.ID, ValueText: "B"})
			if err != nil {
				t.Fatal(err)
			}
			if l := layoutOf(t, changes, "source_metadata_layout"); l.Fields["sort_order"].New != 1 {
				t.Fatalf("layout %+v", l.Fields)
			}
		}},
		{"AC-2.3 a dismissed or reordered field records the value alone", func(t *testing.T) {
			c, userID, src, _, _, f1, f2 := applyWorld(t)
			o := ownerOps{t: t, c: c, userID: userID, owner: sourceOwner(src.ID)}
			if err := runDismissSuggestion(c, userID, src.ID, f1.ID); err != nil {
				t.Fatal(err)
			}
			if err := runReorder(c, userID, src.ID, [][]byte{f2.ID}); err != nil {
				t.Fatal(err)
			}
			for _, f := range [][]byte{f1.ID, f2.ID} {
				_, changes, err := o.set(Input{FieldID: f, ValueText: "X"})
				if err != nil {
					t.Fatal(err)
				}
				if want := []string{"source_metadata create"}; !slices.Equal(dbtest.ChangeKinds(changes), want) {
					t.Fatalf("changes %v want %v", dbtest.ChangeKinds(changes), want)
				}
			}
		}},
		{"AC-2.4 a changed value is an update alone", func(t *testing.T) {
			c, userID, src, _, _, f1, _ := applyWorld(t)
			o := ownerOps{t: t, c: c, userID: userID, owner: sourceOwner(src.ID)}
			if _, _, err := o.set(Input{FieldID: f1.ID, ValueText: "A"}); err != nil {
				t.Fatal(err)
			}
			_, changes, err := o.set(Input{FieldID: f1.ID, ValueText: "B"})
			if err != nil {
				t.Fatal(err)
			}
			if want := []string{"source_metadata update"}; !slices.Equal(dbtest.ChangeKinds(changes), want) {
				t.Fatalf("changes %v want %v", dbtest.ChangeKinds(changes), want)
			}
		}},
		{"AC-2.5 an Artifact's first value", func(t *testing.T) {
			c, userID, src, _, _, f1, _ := applyWorld(t)
			o := ownerOps{t: t, c: c, userID: userID, owner: newLevelOwner(t, c, userID, src, vocabkey.LevelArtifact)}
			_, changes, err := o.set(Input{FieldID: f1.ID, ValueText: "A"})
			if err != nil {
				t.Fatal(err)
			}
			if want := []string{"artifact_metadata create", "artifact_metadata_layout create"}; !slices.Equal(dbtest.ChangeKinds(changes), want) {
				t.Fatalf("changes %v want %v", dbtest.ChangeKinds(changes), want)
			}
			if l := layoutOf(t, changes, "artifact_metadata_layout"); l.Fields["sort_order"].New != 0 {
				t.Fatalf("layout %+v", l.Fields)
			}
		}},
	}
	for _, tt := range tests {
		t.Run(tt.name, tt.run)
	}
}

// TestLayoutCreateRecordsWholeRow holds every writer that creates a layout row
// to one create change: the stored row's columns, whichever column it set.
func TestLayoutCreateRecordsWholeRow(t *testing.T) {
	changesOf := func(t *testing.T, c *database.Catalog, userID []byte, action string, fn func(tx *database.Tx) ([]rowchange.Change, error)) []rowchange.Change {
		t.Helper()
		var changes []rowchange.Change
		if _, err := writes.RunChanges(c, writes.Op{Action: action, UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				var err error
				changes, err = fn(tx)
				return changes, err
			}); err != nil {
			t.Fatal(err)
		}
		return changes
	}
	tests := []struct {
		name          string
		write         func(t *testing.T, c *database.Catalog, userID []byte, owner Owner, fieldID []byte) []rowchange.Change
		wantSortOrder int
		wantDismissed bool
	}{
		{"Set appends the row", func(t *testing.T, c *database.Catalog, userID []byte, owner Owner, fieldID []byte) []rowchange.Change {
			_, changes, err := runSetOwner(c, userID, owner, Input{FieldID: fieldID, ValueText: "A"})
			if err != nil {
				t.Fatal(err)
			}
			return changes
		}, 0, false},
		{"Apply inserts the row as given", func(t *testing.T, c *database.Catalog, userID []byte, owner Owner, fieldID []byte) []rowchange.Change {
			return changesOf(t, c, userID, "update_metadata", func(tx *database.Tx) ([]rowchange.Change, error) {
				return Apply(tx, userID, owner, Draft{Layout: []LayoutRow{{FieldID: fieldID, SortOrder: 0, Dismissed: true}}})
			})
		}, 0, true},
		{"DismissSuggestion creates the row", func(t *testing.T, c *database.Catalog, userID []byte, owner Owner, fieldID []byte) []rowchange.Change {
			return changesOf(t, c, userID, "dismiss_metadata_suggestion", func(tx *database.Tx) ([]rowchange.Change, error) {
				return DismissSuggestion(tx, userID, owner, fieldID)
			})
		}, 0, true},
		{"Reorder creates the row", func(t *testing.T, c *database.Catalog, userID []byte, owner Owner, fieldID []byte) []rowchange.Change {
			return changesOf(t, c, userID, "reorder_metadata", func(tx *database.Tx) ([]rowchange.Change, error) {
				return Reorder(tx, userID, owner, [][]byte{fieldID})
			})
		}, 0, false},
	}
	wantKeys := []string{"dismissed", "field_id", "sort_order", "source_id"}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c, userID, src, _, _, f1, _ := applyWorld(t)
			changes := tt.write(t, c, userID, sourceOwner(src.ID), f1.ID)
			var layout []rowchange.Change
			for _, ch := range changes {
				if ch.EntityType == "source_metadata_layout" {
					layout = append(layout, ch)
				}
			}
			if len(layout) != 1 || layout[0].Action != rowchange.ActionCreate {
				t.Fatalf("layout changes %v want one create", dbtest.ChangeKinds(changes))
			}
			l := layout[0]
			keys := make([]string, 0, len(l.Fields))
			for k := range l.Fields {
				keys = append(keys, k)
			}
			sort.Strings(keys)
			if !slices.Equal(keys, wantKeys) {
				t.Fatalf("create keys %v want %v", keys, wantKeys)
			}
			if l.Fields["sort_order"].New != tt.wantSortOrder || l.Fields["dismissed"].New != tt.wantDismissed {
				t.Fatalf("create %+v want sort_order %d dismissed %v", l.Fields, tt.wantSortOrder, tt.wantDismissed)
			}
		})
	}
}
