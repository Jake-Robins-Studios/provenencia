package database

import (
	"encoding/json"
	"sync"

	"github.com/mattn/go-sqlite3"
)

// RowCount is what one write did to the rows of one table: rows it added that
// are still there and rows that were there before it and it removed.
type RowCount struct{ Added, Removed int }

// rowCounter counts the rows a connection's writes add to and remove from each
// table since it was last emptied. A row added and removed again is in neither
// count. Updates are not counted.
type rowCounter struct {
	mu      sync.Mutex
	added   map[string]map[int64]struct{}
	removed map[string]int
}

func newRowCounter() *rowCounter {
	return &rowCounter{added: map[string]map[int64]struct{}{}, removed: map[string]int{}}
}

func (r *rowCounter) hook(op int, db, table string, rowid int64) {
	if db != "main" {
		return
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	switch op {
	case sqlite3.SQLITE_INSERT:
		if r.added[table] == nil {
			r.added[table] = map[int64]struct{}{}
		}
		r.added[table][rowid] = struct{}{}
	case sqlite3.SQLITE_DELETE:
		if _, ok := r.added[table][rowid]; ok {
			delete(r.added[table], rowid)
			return
		}
		r.removed[table]++
	}
}

// take returns the counts as JSON, naming only tables with a nonzero count,
// and empties the counter.
func (r *rowCounter) take() (string, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	out := map[string]RowCount{}
	for table, ids := range r.added {
		if len(ids) > 0 {
			out[table] = RowCount{Added: len(ids)}
		}
	}
	for table, n := range r.removed {
		if n > 0 {
			c := out[table]
			c.Removed = n
			out[table] = c
		}
	}
	r.added = map[string]map[int64]struct{}{}
	r.removed = map[string]int{}
	b, err := json.Marshal(out)
	return string(b), err
}

// rowCountsFunc is the SQL function that returns the counts and empties them.
const rowCountsFunc = "provenencia_row_counts"

// emptyRowCounts drops the rows written since the counter was last emptied
// (setup, the audit's own tables), so a write counts only its own. It does
// nothing when the catalog does not count rows.
func (c *Catalog) emptyRowCounts() error {
	if !c.countsRows {
		return nil
	}
	var drop string
	return c.db.QueryRow(`SELECT ` + rowCountsFunc + `()`).Scan(&drop)
}

// registerRowCounts registers the update hook and the SQL function
// rowCountsFunc on conn, both over one counter. Only verify mode
// calls it.
func registerRowCounts(conn *sqlite3.SQLiteConn) error {
	r := newRowCounter()
	conn.RegisterUpdateHook(r.hook)
	return conn.RegisterFunc(rowCountsFunc, r.take, false)
}

// TakeRowCounts returns, per table, the rows added and removed on this
// connection since the write began, and empties the counts. on is false, with
// no query, when the catalog does not count rows (verify mode is off).
func (t *Tx) TakeRowCounts() (counts map[string]RowCount, on bool, err error) {
	if t == nil || t.catalog == nil || !t.catalog.countsRows {
		return nil, false, nil
	}
	var raw string
	if err := t.Tx.QueryRow(`SELECT ` + rowCountsFunc + `()`).Scan(&raw); err != nil {
		return nil, true, err
	}
	counts = map[string]RowCount{}
	if err := json.Unmarshal([]byte(raw), &counts); err != nil {
		return nil, true, err
	}
	return counts, true, nil
}
