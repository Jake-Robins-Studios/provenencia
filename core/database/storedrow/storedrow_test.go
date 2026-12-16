package storedrow_test

import (
	"bytes"
	"database/sql"
	"errors"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/storedrow"
)

func id(b byte) []byte { return bytes.Repeat([]byte{b}, 16) }

func catalog(t *testing.T) *sql.DB {
	t.Helper()
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { c.Close() })
	return dbtest.MustDB(t, c)
}

func TestReadAndOne(t *testing.T) {
	const layoutInsert = `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, ?)`
	cases := []struct {
		name  string
		setup func(t *testing.T, db *sql.DB)
		check func(t *testing.T, db *sql.DB)
	}{
		{"citation_bool_and_null", func(t *testing.T, db *sql.DB) {
			dbtest.Damage(t, db, `INSERT INTO citations (id, ref, artifact_id, graph_id, locator_json, transcription_uncertain)
				VALUES (?, 'CIT-1', ?, ?, '{}', 1)`, id(1), id(2), id(3))
		}, func(t *testing.T, db *sql.DB) {
			r, err := storedrow.One(db, "citations", "id = ?", id(1))
			if err != nil {
				t.Fatal(err)
			}
			want := map[string]any{
				"id": database.UUIDString(id(1)), "ref": "CIT-1", "artifact_id": database.UUIDString(id(2)),
				"graph_id": database.UUIDString(id(3)), "locator_json": "{}", "transcription": nil, "label": nil,
				"transcription_uncertain": true, "transcription_note": nil,
			}
			if len(r.Fields) != len(want) {
				t.Fatalf("fields = %v", r.Fields)
			}
			for k, v := range want {
				if r.Fields[k] != v {
					t.Errorf("%s = %#v, want %#v", k, r.Fields[k], v)
				}
			}
			if r.Entity != "citation" || !bytes.Equal(r.EntityID, id(1)) {
				t.Errorf("entity = %q %x", r.Entity, r.EntityID)
			}
		}},
		{"binding_int_and_property_id", func(t *testing.T, db *sql.DB) {
			dbtest.Damage(t, db, `INSERT INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 3)`, id(4), id(5))
		}, func(t *testing.T, db *sql.DB) {
			b, err := storedrow.One(db, "subject_type_properties", "property_id = ?", id(5))
			if err != nil {
				t.Fatal(err)
			}
			if v, ok := b.Fields["sort_order"].(int); !ok || v != 3 {
				t.Errorf("sort_order = %#v, want int 3", b.Fields["sort_order"])
			}
			if !bytes.Equal(b.EntityID, id(5)) {
				t.Errorf("binding entity id = %x, want the property id", b.EntityID)
			}
		}},
		{"layout_rowid_order", func(t *testing.T, db *sql.DB) {
			for i, f := range []byte{9, 8} {
				dbtest.Damage(t, db, layoutInsert, id(6), id(f), i)
			}
		}, func(t *testing.T, db *sql.DB) {
			layouts, err := storedrow.Read(db, "source_metadata_layout", "source_id = ?", id(6))
			if err != nil || len(layouts) != 2 {
				t.Fatalf("layouts = %v, %v", layouts, err)
			}
			if !bytes.Equal(layouts[0].EntityID, id(9)) || !bytes.Equal(layouts[1].EntityID, id(8)) {
				t.Errorf("layouts not in rowid order: %x, %x", layouts[0].EntityID, layouts[1].EntityID)
			}
			if layouts[0].Fields["dismissed"] != false {
				t.Errorf("dismissed = %#v, want false", layouts[0].Fields["dismissed"])
			}
		}},
		{"unknown_table", nil, func(t *testing.T, db *sql.DB) {
			if _, err := storedrow.Read(db, "no_such_table", "1 = 1"); err == nil {
				t.Error("an unknown table read without an error")
			}
		}},
		{"no_entity", nil, func(t *testing.T, db *sql.DB) {
			if _, err := storedrow.Read(db, "audit_changes", "1 = 1"); err == nil {
				t.Error("a table with no entity read without an error")
			}
		}},
		{"none", nil, func(t *testing.T, db *sql.DB) {
			if _, err := storedrow.One(db, "source_metadata_layout", "source_id = ?", id(1)); err != sql.ErrNoRows {
				t.Errorf("err = %v, want sql.ErrNoRows", err)
			}
		}},
		{"two", func(t *testing.T, db *sql.DB) {
			for i, f := range []byte{2, 3} {
				dbtest.Damage(t, db, layoutInsert, id(1), id(f), i)
			}
		}, func(t *testing.T, db *sql.DB) {
			if _, err := storedrow.One(db, "source_metadata_layout", "source_id = ?", id(1)); err == nil || err == sql.ErrNoRows {
				t.Errorf("err = %v, want a not-one error", err)
			}
		}},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			db := catalog(t)
			if c.setup != nil {
				c.setup(t, db)
			}
			c.check(t, db)
		})
	}
}

func TestUpdated(t *testing.T) {
	layoutKey := []string{"source_id", "field_id"}
	cases := []struct {
		name string
		sql  string
		keep []string
		want func(t *testing.T, ch *rowchange.Change)
	}{
		{"equal_rows", ``, layoutKey, func(t *testing.T, ch *rowchange.Change) {
			if ch != nil {
				t.Errorf("equal rows: %v, want nil", ch)
			}
		}},
		{"sort_order_with_keep", `UPDATE source_metadata_layout SET sort_order = 2`, layoutKey, func(t *testing.T, ch *rowchange.Change) {
			if ch == nil || ch.EntityType != "source_metadata_layout" || !bytes.Equal(ch.EntityID, id(2)) {
				t.Fatalf("change = %+v", ch)
			}
			if len(ch.Fields) != 3 {
				t.Fatalf("fields = %v", ch.Fields)
			}
			for _, k := range layoutKey {
				if d := ch.Fields[k]; d.Old != d.New || d.Old == nil {
					t.Errorf("%s = %v, want {x -> x}", k, d)
				}
			}
			if d := ch.Fields["sort_order"]; d.Old != 1 || d.New != 2 {
				t.Errorf("sort_order = %v", d)
			}
		}},
		{"only_keep_key_changed", `UPDATE source_metadata_layout SET dismissed = 1`, []string{"dismissed"}, func(t *testing.T, ch *rowchange.Change) {
			if ch == nil || len(ch.Fields) != 1 || ch.Fields["dismissed"].Old != false || ch.Fields["dismissed"].New != true {
				t.Errorf("only a keep key changed: %+v", ch)
			}
		}},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			db := catalog(t)
			dbtest.Damage(t, db, `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, 1)`, id(1), id(2))
			read := func() storedrow.Row {
				t.Helper()
				r, err := storedrow.One(db, "source_metadata_layout", "source_id = ? AND field_id = ?", id(1), id(2))
				if err != nil {
					t.Fatal(err)
				}
				return r
			}
			before := read()
			if c.sql != "" {
				dbtest.Damage(t, db, c.sql)
			}
			c.want(t, storedrow.Updated(before, read(), c.keep...))
		})
	}
}

// TestWriters runs Create, Update and Delete over one layout row.
func TestWriters(t *testing.T) {
	const where = "source_id = ? AND field_id = ?"
	args := []any{id(1), id(2)}
	cases := []struct {
		name string
		run  func(t *testing.T, db *sql.DB)
	}{
		{"create", func(t *testing.T, db *sql.DB) {
			ch, err := storedrow.Create(db, "source_metadata_layout", where, args, func() error {
				dbtest.Damage(t, db, `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, 1)`, id(1), id(2))
				return nil
			})
			if err != nil || ch.Action != rowchange.ActionCreate || ch.Fields["sort_order"].New != 1 || ch.Fields["dismissed"].New != false {
				t.Errorf("Create = %+v, %v", ch, err)
			}
		}},
		{"create_write_fails", func(t *testing.T, db *sql.DB) {
			boom := errors.New("boom")
			if _, err := storedrow.Create(db, "source_metadata_layout", where, args, func() error { return boom }); err != boom {
				t.Errorf("err = %v, want the write's error", err)
			}
		}},
		{"update", func(t *testing.T, db *sql.DB) {
			dbtest.Damage(t, db, `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, 1)`, id(1), id(2))
			ch, err := storedrow.Update(db, "source_metadata_layout", where, args, func() error {
				_, err := db.Exec(`UPDATE source_metadata_layout SET sort_order = 4`)
				return err
			}, "source_id", "field_id")
			if err != nil || ch == nil || len(ch.Fields) != 3 || ch.Fields["sort_order"].New != 4 {
				t.Errorf("Update = %+v, %v", ch, err)
			}
		}},
		{"update_nothing_changed", func(t *testing.T, db *sql.DB) {
			dbtest.Damage(t, db, `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, 1)`, id(1), id(2))
			ch, err := storedrow.Update(db, "source_metadata_layout", where, args, func() error { return nil })
			if err != nil || ch != nil {
				t.Errorf("Update = %+v, %v, want nil, nil", ch, err)
			}
		}},
		{"update_missing_row", func(t *testing.T, db *sql.DB) {
			if _, err := storedrow.Update(db, "source_metadata_layout", where, args, func() error { return nil }); err != sql.ErrNoRows {
				t.Errorf("err = %v, want sql.ErrNoRows", err)
			}
		}},
		{"delete", func(t *testing.T, db *sql.DB) {
			dbtest.Damage(t, db, `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, 1)`, id(1), id(2))
			ch, err := storedrow.Delete(db, "source_metadata_layout", where, args, func() error {
				_, err := db.Exec(`DELETE FROM source_metadata_layout`)
				return err
			})
			if err != nil || ch.Action != rowchange.ActionDelete || ch.Fields["sort_order"].Old != 1 {
				t.Errorf("Delete = %+v, %v", ch, err)
			}
		}},
		{"delete_missing_row", func(t *testing.T, db *sql.DB) {
			if _, err := storedrow.Delete(db, "source_metadata_layout", where, args, func() error { return nil }); err != sql.ErrNoRows {
				t.Errorf("err = %v, want sql.ErrNoRows", err)
			}
		}},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) { c.run(t, catalog(t)) })
	}
}

func TestIDColumnOf(t *testing.T) {
	for table, want := range map[string]string{
		"evidence_graph_artifacts": "graph_id", "subject_type_properties": "property_id",
		"citation_metadata_layout": "field_id", "citations": "id", "sources": "id",
	} {
		if got := effects.IDColumnOf(table); got != want {
			t.Errorf("IDColumnOf(%s) = %s, want %s", table, got, want)
		}
	}
}
