package storedrow_test

import (
	"bytes"
	"database/sql"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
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

func TestRead(t *testing.T) {
	db := catalog(t)
	dbtest.Damage(t, db, `INSERT INTO citations (id, ref, artifact_id, graph_id, locator_json, transcription_uncertain)
		VALUES (?, 'CIT-1', ?, ?, '{}', 1)`, id(1), id(2), id(3))
	rows, err := storedrow.Read(db, "citations", "id = ?", id(1))
	if err != nil || len(rows) != 1 {
		t.Fatalf("Read = %v, %v", rows, err)
	}
	r := rows[0]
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

	dbtest.Damage(t, db, `INSERT INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 3)`, id(4), id(5))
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

	for i, f := range []byte{9, 8} {
		dbtest.Damage(t, db, `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, ?)`, id(6), id(f), i)
	}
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

	if _, err := storedrow.Read(db, "no_such_table", "1 = 1"); err == nil {
		t.Error("an unknown table read without an error")
	}
	if _, err := storedrow.Read(db, "audit_changes", "1 = 1"); err == nil {
		t.Error("a table with no entity read without an error")
	}
}

func TestOne(t *testing.T) {
	db := catalog(t)
	if _, err := storedrow.One(db, "source_metadata_layout", "source_id = ?", id(1)); err != sql.ErrNoRows {
		t.Errorf("none: err = %v, want sql.ErrNoRows", err)
	}
	for i, f := range []byte{2, 3} {
		dbtest.Damage(t, db, `INSERT INTO source_metadata_layout (source_id, field_id, sort_order) VALUES (?, ?, ?)`, id(1), id(f), i)
	}
	if _, err := storedrow.One(db, "source_metadata_layout", "source_id = ?", id(1)); err == nil || err == sql.ErrNoRows {
		t.Errorf("two rows: err = %v, want a not-one error", err)
	}
}

func TestUpdated(t *testing.T) {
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
	if ch := storedrow.Updated(before, read(), "source_id", "field_id"); ch != nil {
		t.Errorf("equal rows: %v, want nil", ch)
	}
	dbtest.Damage(t, db, `UPDATE source_metadata_layout SET sort_order = 2`)
	ch := storedrow.Updated(before, read(), "source_id", "field_id")
	if ch == nil || ch.EntityType != "source_metadata_layout" || !bytes.Equal(ch.EntityID, id(2)) {
		t.Fatalf("change = %+v", ch)
	}
	if len(ch.Fields) != 3 {
		t.Fatalf("fields = %v", ch.Fields)
	}
	for _, k := range []string{"source_id", "field_id"} {
		if d := ch.Fields[k]; d.Old != d.New || d.Old == nil {
			t.Errorf("%s = %v, want {x -> x}", k, d)
		}
	}
	if d := ch.Fields["sort_order"]; d.Old != 1 || d.New != 2 {
		t.Errorf("sort_order = %v", d)
	}

	dbtest.Damage(t, db, `UPDATE source_metadata_layout SET dismissed = 1, sort_order = 2`)
	after := read()
	only := storedrow.Updated(read2(t, db, before, 2), after, "dismissed")
	if only == nil || len(only.Fields) != 1 || only.Fields["dismissed"].Old != false || only.Fields["dismissed"].New != true {
		t.Errorf("only a keep key changed: %+v", only)
	}
}

// read2 is before with its sort_order set, so a later row differs from it in
// dismissed alone.
func read2(t *testing.T, db *sql.DB, before storedrow.Row, order int) storedrow.Row {
	t.Helper()
	fields := map[string]any{}
	for k, v := range before.Fields {
		fields[k] = v
	}
	fields["sort_order"] = order
	before.Fields = fields
	return before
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
