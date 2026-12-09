package writes

import (
	"errors"
	"fmt"
	"maps"
	"slices"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

// ErrUnrecordedRow marks a verify-mode write whose creates and deletes differ
// from the audited rows it added and removed.
var ErrUnrecordedRow = errors.New("writes: a write added or removed an audited row it did not record")

// checkRowCounts compares, for every audited table, the rows the write added
// and removed with the create and delete changes the closure returned. A
// marked (Unaudited) change counts: it is returned so the check sees the row,
// and recorded nowhere. Updates are not compared. It does nothing when the
// catalog does not count rows (verify mode is off).
func checkRowCounts(tx *database.Tx, changes []rowchange.Change) error {
	counts, on, err := tx.TakeRowCounts()
	if err != nil || !on {
		return err
	}
	recorded := map[string]database.RowCount{}
	for _, ch := range changes {
		table, audited, err := effects.AuditedTable(ch.EntityType)
		if err != nil {
			return err
		}
		if !audited {
			continue
		}
		c := recorded[table]
		switch ch.Action {
		case rowchange.ActionCreate:
			c.Added++
		case rowchange.ActionDelete:
			c.Removed++
		}
		recorded[table] = c
	}
	tables := map[string]struct{}{}
	for table := range recorded {
		tables[table] = struct{}{}
	}
	for table := range counts {
		if entity, ok := effects.EntityOf(table); ok {
			_, audited, err := effects.AuditedTable(entity)
			if err != nil {
				return fmt.Errorf("writes: table %s: %w", table, err)
			}
			if audited {
				tables[table] = struct{}{}
			}
		}
	}
	var clauses []string
	for _, table := range slices.Sorted(maps.Keys(tables)) {
		if got, want := counts[table], recorded[table]; got != want {
			clauses = append(clauses, fmt.Sprintf("%s: %d added, %d removed, recorded %d created, %d deleted",
				table, got.Added, got.Removed, want.Added, want.Removed))
		}
	}
	if len(clauses) > 0 {
		return fmt.Errorf("%w: %s", ErrUnrecordedRow, strings.Join(clauses, " | "))
	}
	return nil
}
