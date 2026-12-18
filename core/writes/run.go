// Package writes is the transaction around a catalog write: the row changes,
// the audit revision, and the derived data the effects registry names.
package writes

import (
	"errors"
	"log"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/audit"
	"github.com/Jake-Robins-Studios/provenencia/core/database/autoreconciler"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/project"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
)

// Op is the audit action for one Run.
type Op struct {
	Action      string
	Description string
	UserID      []byte
}

// Result is the commit RunChanges recorded: its revision, when it was
// recorded, and what the effects registry resolved. Revision is zero when the
// closure changed nothing.
type Result = effects.Commit

// RunChanges begins a transaction, runs fn, and on a non-empty change list
// resolves its effects, records audit and recomputes handles for the audited
// changes, reprojects the search documents the effects name, commits, runs
// AfterCommit, then notifies listeners. In verify mode
// (PROVENENCIA_GRAPH_VERIFY=1) a write whose audited rows added or removed
// differ from the creates and deletes it returned fails with
// ErrUnrecordedRow before COMMIT, and nothing is written (a marked,
// Unaudited change counts). A listener error that wraps graphcache.ErrVerify
// is returned after COMMIT; that write's rows are committed. A closure error
// or an empty change list rolls back and does not notify. A change list whose every row names an
// Unaudited table records no revision and sends no notice, but still
// reprojects the search documents those tables declare, in the same
// transaction.
// A second write (Run or RunChanges) on the same catalog, including from
// AfterCommit or a listener, returns database.ErrWriteReentry. RunChanges does
// not take the catalog session lock.
func RunChanges(c *database.Catalog, op Op, fn func(tx *database.Tx) ([]rowchange.Change, error)) (Result, error) {
	tx, err := c.BeginWrite()
	if err != nil {
		return Result{}, err
	}
	defer c.EndWrite()
	defer func() { _ = tx.Rollback() }()

	changes, err := fn(tx)
	if err != nil {
		return Result{}, err
	}
	if err := checkRowCounts(tx, changes); err != nil {
		return Result{}, err
	}
	if len(changes) == 0 {
		return Result{}, nil
	}
	audited, err := effects.WithoutUnaudited(changes)
	if err != nil {
		return Result{}, err
	}
	set, err := effects.Resolve(tx.Tx, changes)
	if err != nil {
		return Result{}, err
	}
	var rev int64
	var at string
	if len(audited) > 0 {
		at = project.NowUTC()
		rev, err = audit.Record(tx.Tx, audit.Revision{
			UserID:      op.UserID,
			ActionType:  op.Action,
			Description: op.Description,
			CreatedAt:   at,
			Changes:     audited,
		}, set)
		if err != nil {
			return Result{}, err
		}
		if len(set.Handles) > 0 {
			deps, ends, err := autoreconciler.RecomputeReported(tx.Tx, set.Handles, set.Relabeled)
			if err != nil {
				return Result{}, err
			}
			set.SummaryDeps = deps
			set.LinkEnds = ends
		}
	}
	if len(set.Search) > 0 {
		if err := searchindex.Reproject(tx.Tx, set.Search); err != nil {
			return Result{}, err
		}
	}
	if err := tx.Commit(); err != nil {
		return Result{}, err
	}
	// The commit has landed, so nothing after it fails the call, except a Verify
	// mismatch in verify mode: returning an error made the client retry a write
	// that saved. A failure or a panic drops every listener and is logged.
	commit := Result{Activity: effects.Activity{Revision: rev, At: at}, Effects: set}
	if len(audited) > 0 {
		c.RecordCommit(commit)
	}
	if err := tx.RunAfterCommit(); err != nil {
		log.Printf("provenencia: after commit rev %d: %v", rev, err)
		c.DropListeners()
	} else if len(audited) > 0 {
		if err := c.Notify(commit); err != nil {
			log.Printf("provenencia: listener after commit rev %d: %v", rev, err)
			// Verify mode runs only under test: a cache that differs from the
			// catalog fails the write that made it.
			if errors.Is(err, graphcache.ErrVerify) {
				return Result{}, err
			}
		}
	}
	if len(audited) == 0 {
		return Result{}, nil
	}
	return commit, nil
}

// Run is RunChanges for a closure that also returns a value: the created or
// updated row.
func Run[T any](c *database.Catalog, op Op, fn func(tx *database.Tx) (T, []rowchange.Change, error)) (T, Result, error) {
	var value T
	res, err := RunChanges(c, op, func(tx *database.Tx) ([]rowchange.Change, error) {
		v, changes, err := fn(tx)
		value = v
		return changes, err
	})
	if err != nil {
		var zero T
		return zero, Result{}, err
	}
	return value, res, nil
}

// Call is Run for a caller that does not need the revision. Tests use it.
func Call[T any](c *database.Catalog, op Op, fn func(tx *database.Tx) (T, []rowchange.Change, error)) (T, error) {
	value, _, err := Run(c, op, fn)
	return value, err
}
