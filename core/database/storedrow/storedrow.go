// Package storedrow reads a catalog row as SQLite stores it and turns every
// column into an audit field by its stored type, so a create, an update and a
// delete of an audited table record the same keys and values with no column
// list to keep in step with the schema.
//
// It imports no writer package: deleteimpact and every writer record through
// it.
package storedrow

import (
	"database/sql"
	"fmt"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

// Row is one stored row as an audit change records it.
type Row struct {
	Table, Entity string
	RowID         int64
	// EntityID is the stored bytes of the table's id column
	// (effects.IDColumnOf), as the change carries them.
	EntityID []byte
	// Fields is every column by name. A value is nil, a UUID string for an id, a
	// string, a bool for a column the table declares in Bools, an int, or a
	// float64; never a []byte.
	Fields map[string]any
}

// Create runs write, which inserts the row (and finishes it, when a second
// statement sets a column), then reads the row matching where and returns its
// create change.
func Create(q database.Querier, table, where string, args []any, write func() error) (rowchange.Change, error) {
	if err := write(); err != nil {
		return rowchange.Change{}, err
	}
	row, err := One(q, table, where, args...)
	if err != nil {
		return rowchange.Change{}, err
	}
	return row.Created(), nil
}

// Update reads the row matching where, runs write, reads it again and returns
// the update change (Updated with keep). It is nil when write changed nothing.
// A row that is not there is sql.ErrNoRows, from the first read.
func Update(q database.Querier, table, where string, args []any, write func() error, keep ...string) (*rowchange.Change, error) {
	before, err := One(q, table, where, args...)
	if err != nil {
		return nil, err
	}
	if err := write(); err != nil {
		return nil, err
	}
	after, err := One(q, table, where, args...)
	if err != nil {
		return nil, err
	}
	return Updated(before, after, keep...), nil
}

// Delete reads the row matching where, runs write, which removes it, and
// returns its delete change.
func Delete(q database.Querier, table, where string, args []any, write func() error) (rowchange.Change, error) {
	before, err := One(q, table, where, args...)
	if err != nil {
		return rowchange.Change{}, err
	}
	if err := write(); err != nil {
		return rowchange.Change{}, err
	}
	return before.Deleted(), nil
}

// Read is every row of table matching where, in rowid order. where is SQL the
// caller writes, with args bound to it; table must be a catalog table with an
// audited entity.
func Read(q database.Querier, table, where string, args ...any) ([]Row, error) {
	spec, ok := catalogmodel.TableNamed(table)
	if !ok {
		return nil, fmt.Errorf("storedrow: unknown table %q", table)
	}
	entity, ok := effects.EntityOf(table)
	if !ok {
		return nil, fmt.Errorf("storedrow: table %q has no entity", table)
	}
	idCol := effects.IDColumnOf(table)
	rows, err := q.Query(`SELECT rowid, * FROM `+table+` WHERE `+where+` ORDER BY rowid`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	cols, err := rows.Columns()
	if err != nil {
		return nil, err
	}
	bools := make(map[string]bool, len(spec.Bools))
	for _, b := range spec.Bools {
		bools[b] = true
	}
	var out []Row
	for rows.Next() {
		raw := make([]any, len(cols))
		dest := make([]any, len(cols))
		for i := range raw {
			dest[i] = &raw[i]
		}
		if err := rows.Scan(dest...); err != nil {
			return nil, err
		}
		r := Row{Table: table, Entity: entity, Fields: make(map[string]any, len(cols)-1)}
		rowid, ok := raw[0].(int64)
		if !ok {
			return nil, fmt.Errorf("storedrow: %s rowid is %T", table, raw[0])
		}
		r.RowID = rowid
		hasID := false
		for i := 1; i < len(cols); i++ {
			name := cols[i]
			if name == idCol {
				id, _ := raw[i].([]byte)
				r.EntityID = append([]byte(nil), id...)
				hasID = true
			}
			v, err := encode(raw[i], bools[name])
			if err != nil {
				return nil, fmt.Errorf("storedrow: %s.%s: %w", table, name, err)
			}
			r.Fields[name] = v
		}
		if !hasID {
			return nil, fmt.Errorf("storedrow: %s has no id column %q", table, idCol)
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// One is the single row of table matching where. It returns sql.ErrNoRows when
// none matches and an error when more than one does.
func One(q database.Querier, table, where string, args ...any) (Row, error) {
	rows, err := Read(q, table, where, args...)
	if err != nil {
		return Row{}, err
	}
	switch len(rows) {
	case 0:
		return Row{}, sql.ErrNoRows
	case 1:
		return rows[0], nil
	}
	return Row{}, fmt.Errorf("storedrow: %s: %d rows match %q", table, len(rows), where)
}

// encode is the audit value of one stored column value.
func encode(v any, isBool bool) (any, error) {
	switch t := v.(type) {
	case nil:
		return nil, nil
	case []byte:
		return database.UUIDJSON(t), nil
	case string:
		return t, nil
	case int64:
		if isBool {
			return t != 0, nil
		}
		return int(t), nil
	case float64:
		return t, nil
	}
	return nil, fmt.Errorf("stored value of type %T", v)
}

// Created is the create change of the row: every column, old nil.
func (r Row) Created() rowchange.Change {
	return rowchange.Created(r.Entity, r.EntityID, r.Fields)
}

// Deleted is the delete change of the row: every column, new nil.
func (r Row) Deleted() rowchange.Change {
	return rowchange.Deleted(r.Entity, r.EntityID, r.Fields)
}

// Updated is the update change from before to after: the columns that differ,
// and, when any does, each keep column too, as {old: before, new: after} even
// where it did not change, so a scope that reads the owner and field of a
// layout row finds them. It is nil when nothing differs.
func Updated(before, after Row, keep ...string) *rowchange.Change {
	ch := rowchange.Updated(before.Entity, before.EntityID, before.Fields, after.Fields)
	if ch == nil {
		return nil
	}
	for _, k := range keep {
		if _, ok := ch.Fields[k]; !ok {
			ch.Fields[k] = rowchange.FieldDiff{Old: before.Fields[k], New: after.Fields[k]}
		}
	}
	return ch
}
