// Package autoreconcilertest holds the shared test check that the
// auto-reconciler cache upkeep left equals a rebuild from truth tables.
package autoreconcilertest

import (
	"database/sql"
	"fmt"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/autoreconciler"
)

// AssertCacheMatchesRebuild fails the test when the cache the writes upkept
// differs from autoreconciler.Rebuild's (run on a rolled-back transaction, so
// it changes nothing).
func AssertCacheMatchesRebuild(t testing.TB, c *database.Catalog) {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	before := dump(t, db)
	err = c.Read(func(tx *sql.Tx) error {
		if err := autoreconciler.Rebuild(tx); err != nil {
			return err
		}
		if after := dump(t, tx); after != before {
			t.Fatalf("upkeep differs from a rebuild\nupkeep:\n%s\nrebuild:\n%s", before, after)
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
}

func dump(t testing.TB, q database.Querier) string {
	t.Helper()
	var b strings.Builder
	for _, table := range []string{"auto_reconciler_values", "auto_reconciler_outcomes"} {
		rows, err := q.Query(`SELECT * FROM ` + table + ` ORDER BY 1, 2, 3`)
		if err != nil {
			t.Fatal(err)
		}
		cols, _ := rows.Columns()
		for rows.Next() {
			vals := make([]any, len(cols))
			ptrs := make([]any, len(cols))
			for i := range vals {
				ptrs[i] = &vals[i]
			}
			if err := rows.Scan(ptrs...); err != nil {
				t.Fatal(err)
			}
			fmt.Fprintf(&b, "%s %v\n", table, vals)
		}
		_ = rows.Close()
	}
	return b.String()
}
