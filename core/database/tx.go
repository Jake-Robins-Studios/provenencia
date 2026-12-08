package database

import (
	"context"
	"database/sql"
	"errors"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbsql"
)

// ErrWriteReentry is a second writes.Run on a catalog that is already inside
// one, including from AfterCommit or a commit listener.
var ErrWriteReentry = apperr.New(apperr.CodeWritesReentry, apperr.KindInternal)

// ErrReadInWrite is a read on the catalog (Catalog.DB, or a query on the
// catalog graph) while a write's transaction is open: the catalog has one
// connection and the transaction holds it, so the read would wait forever. A
// read inside a write uses the Tx. It has no wire code, unlike
// ErrWriteReentry, because no production path reaches it.
var ErrReadInWrite = errors.New("database: a read inside a write must use its transaction")

// writePhase is where a write stands: idle, transaction open, or closed
// (after COMMIT or rollback, still inside writes.RunChanges). Only the open
// phase refuses reads.
type writePhase int

const (
	writeIdle writePhase = iota
	writeOpen
	writeClosed
)

// readErr is ErrReadInWrite while a write's transaction is open.
func (c *Catalog) readErr() error {
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.phase == writeOpen {
		return ErrReadInWrite
	}
	return nil
}

// catalogQuerier is the catalog graph's handle. It holds the *sql.DB the graph
// was attached with, so a read after Close returns the closed-database error,
// and it asks the catalog only for the write phase: it refuses while a write's
// transaction is open.
type catalogQuerier struct {
	c  *Catalog
	db *sql.DB
}

func (q catalogQuerier) Query(query string, args ...any) (*sql.Rows, error) {
	if err := q.c.readErr(); err != nil {
		return nil, err
	}
	return q.db.Query(query, args...)
}

func (q catalogQuerier) QueryRow(query string, args ...any) *sql.Row {
	if err := q.c.readErr(); err != nil {
		return q.db.QueryRowContext(refusedContext{err}, query, args...)
	}
	return q.db.QueryRow(query, args...)
}

// refusedContext is a context that is already done with err. A *sql.Row
// cannot be built with an error, so a refused QueryRow runs on this context:
// database/sql returns the context's Err() before it takes a connection (T-1,
// TestRunRefusesReadInWrite), and Scan returns err.
type refusedContext struct{ err error }

func (refusedContext) Deadline() (time.Time, bool) { return time.Time{}, false }
func (r refusedContext) Done() <-chan struct{} {
	return closedChan
}
func (r refusedContext) Err() error  { return r.err }
func (refusedContext) Value(any) any { return nil }

var closedChan = func() chan struct{} {
	ch := make(chan struct{})
	close(ch)
	return ch
}()

var _ context.Context = refusedContext{}

// Tx is the transaction writes.Run owns. It embeds *sql.Tx so callers can
// query and pass the inner transaction to packages that still take *sql.Tx.
// Run commits and rolls back. A write function does not.
type Tx struct {
	*sql.Tx
	after   []func()
	catalog *Catalog
}

// Querier is the read surface that *sql.DB and *sql.Tx share. A package writes
// one read function over it and exposes a Catalog entry point and a Tx twin, so
// the SQL and scan exist once. A read inside writes.Run must use the Tx: the
// catalog has one connection, and a read on the catalog while the transaction
// is open returns ErrReadInWrite.
type Querier = dbsql.Querier

// Execer is Querier plus Exec: the surface a write takes.
type Execer = dbsql.Execer

// Scanner is *sql.Row or *sql.Rows.
type Scanner = dbsql.Scanner

// Catalog is the catalog this write began on. It is nil for a Tx built outside
// BeginWrite.
func (t *Tx) Catalog() *Catalog {
	if t == nil {
		return nil
	}
	return t.catalog
}

// AfterCommit registers work that runs only after Run commits. A rollback
// drops it. The callback runs while Run still holds the catalog, so a nested
// Run is refused.
func (t *Tx) AfterCommit(fn func()) {
	if t == nil || fn == nil {
		return
	}
	t.after = append(t.after, fn)
}

// RunAfterCommit runs the registered callbacks. writes.Run calls it after
// commit. A callback that panics does not stop the others; the first panic
// returns as an error, with its stack.
func (t *Tx) RunAfterCommit() error {
	if t == nil {
		return nil
	}
	var first error
	for _, fn := range t.after {
		err := recovered(func() error { fn(); return nil })
		if first == nil {
			first = err
		}
	}
	return first
}

// BeginWrite opens the write's transaction (phase open). A read on the catalog
// returns ErrReadInWrite until Tx.Commit or Tx.Rollback closes the phase.
// Only writes.Run calls this.
func (c *Catalog) BeginWrite() (*Tx, error) {
	if c == nil {
		return nil, ErrWriteReentry
	}
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.phase != writeIdle {
		return nil, ErrWriteReentry
	}
	if c.db == nil {
		return nil, ErrClosed
	}
	if c.countsRows {
		// Rows written since the last write (setup, the audit's own tables)
		// are not this write's.
		var drop string
		if err := c.db.QueryRow(`SELECT provenencia_row_counts()`).Scan(&drop); err != nil {
			return nil, err
		}
	}
	sqlTx, err := c.db.Begin()
	if err != nil {
		return nil, err
	}
	c.phase = writeOpen
	return &Tx{Tx: sqlTx, catalog: c}, nil
}

// Read runs fn on one transaction of its own, so every query in fn sees one
// consistent state, and always rolls the transaction back: a read cannot
// commit. A write goes through writes.Run.
func (c *Catalog) Read(fn func(tx *sql.Tx) error) error {
	db, err := c.DB()
	if err != nil {
		return err
	}
	tx, err := db.Begin()
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()
	return fn(tx)
}

// Commit commits the transaction and moves the write to its closed phase,
// whatever the commit returned: database/sql has released the connection.
func (t *Tx) Commit() error {
	err := t.Tx.Commit()
	t.closed()
	return err
}

// Rollback rolls the transaction back and moves the write to its closed phase.
func (t *Tx) Rollback() error {
	err := t.Tx.Rollback()
	t.closed()
	return err
}

func (t *Tx) closed() {
	c := t.catalog
	if c == nil {
		return
	}
	c.mu.Lock()
	if c.phase == writeOpen {
		c.phase = writeClosed
	}
	c.mu.Unlock()
}

// EndWrite ends the write (phase idle). Run defers it so AfterCommit and
// listeners, which run after the close, still count as inside the write and
// refuse a second write.
func (c *Catalog) EndWrite() {
	if c == nil {
		return
	}
	c.mu.Lock()
	c.phase = writeIdle
	c.mu.Unlock()
}

// DeferForeignKeys makes this transaction check foreign keys at commit instead
// of at each statement, so a write may move both sides of a composite key (a
// graph and its Subjects changing Source) in any order. SQLite clears the
// setting at commit or rollback.
func (t *Tx) DeferForeignKeys() error {
	_, err := t.Exec(`PRAGMA defer_foreign_keys = ON`)
	return err
}
