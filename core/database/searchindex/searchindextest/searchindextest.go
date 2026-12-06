// Package searchindextest holds the shared test check that the search
// documents the writes left equal a rebuild from the catalog's tables.
package searchindextest

import (
	"database/sql"
	"fmt"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
)

// AssertDocsMatchRebuild fails the test when the search documents and summary
// inputs the writes upkept differ from searchindex.RebuildAll's (run on a
// rolled-back transaction, so it changes nothing). It compares every kind and
// every column of catalog_search_docs.
func AssertDocsMatchRebuild(t testing.TB, c *database.Catalog) {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	before := dump(t, db)
	err = c.Read(func(tx *sql.Tx) error {
		if err := searchindex.RebuildAll(tx); err != nil {
			return err
		}
		if after := dump(t, tx); after != before {
			t.Fatalf("search documents differ from a rebuild\nupkeep:\n%s\nrebuild:\n%s", before, after)
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
}

// dump is every catalog_search_docs row over every column but rowid, then
// every catalog_search_inputs row, as text.
func dump(t testing.TB, q database.Querier) string {
	t.Helper()
	var cols []string
	info, err := q.Query(`SELECT name FROM pragma_table_info('catalog_search_docs') ORDER BY cid`)
	if err != nil {
		t.Fatal(err)
	}
	for info.Next() {
		var name string
		if err := info.Scan(&name); err != nil {
			t.Fatal(err)
		}
		if name != "rowid" {
			cols = append(cols, name)
		}
	}
	if err := info.Err(); err != nil {
		t.Fatal(err)
	}
	_ = info.Close()
	var b strings.Builder
	dumpTable(t, q, &b, "catalog_search_docs", strings.Join(cols, ", "), "kind, entity_id")
	dumpTable(t, q, &b, "catalog_search_inputs", "hex(dependent_id), hex(input_id), bridge, endpoint, dependent_is_association",
		"dependent_id, input_id, bridge, endpoint")
	return b.String()
}

func dumpTable(t testing.TB, q database.Querier, b *strings.Builder, table, cols, order string) {
	t.Helper()
	rows, err := q.Query(`SELECT ` + cols + ` FROM ` + table + ` ORDER BY ` + order)
	if err != nil {
		t.Fatal(err)
	}
	defer rows.Close()
	n, _ := rows.Columns()
	for rows.Next() {
		vals := make([]any, len(n))
		ptrs := make([]any, len(n))
		for i := range vals {
			ptrs[i] = &vals[i]
		}
		if err := rows.Scan(ptrs...); err != nil {
			t.Fatal(err)
		}
		fmt.Fprintf(b, "%s %v\n", table, vals)
	}
	if err := rows.Err(); err != nil {
		t.Fatal(err)
	}
}

// Doc is the search document of one entity: its title, secondary line and
// body. It fails the test when the document is missing.
func Doc(t testing.TB, c *database.Catalog, kind string, id []byte) (title, secondary, body string) {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if err := db.QueryRow(`SELECT title, secondary, body FROM catalog_search_docs WHERE kind = ? AND entity_id = ?`,
		kind, database.UUIDString(id)).Scan(&title, &secondary, &body); err != nil {
		t.Fatalf("%s %x document: %v", kind, id, err)
	}
	return title, secondary, body
}
