package handlers

import (
	"errors"
	"fmt"
	"log"
	"runtime/debug"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/catalogsession"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest"
	"github.com/google/uuid"
)

var (
	// errInvalidID is any malformed record id: a Subject's, a handle's, an
	// Observation's, not only a Source's.
	errInvalidID     = apperr.New(apperr.CodeRequestInvalidID, apperr.KindUser)
	errInvalidUserID = apperr.New(apperr.CodeUsersInvalid, apperr.KindUser)
)

// errSavedNotRead is the coded error a SavedNotReadError unwraps to.
var errSavedNotRead = apperr.New(apperr.CodeWritesSavedNotRead, apperr.KindInternal)

// SavedNotReadError is a call that failed after its write committed. It carries
// the write's effects so the client can reload what the write touched. Its
// chain holds the coded error alone: the cause is logged, not wrapped, so
// apperr.From finds writes.saved_not_read and not the cause's code.
type SavedNotReadError struct {
	Effects *engine.WriteEffects
}

func (e *SavedNotReadError) Error() string { return apperr.CodeWritesSavedNotRead }

func (e *SavedNotReadError) Unwrap() error { return errSavedNotRead }

// afterCommitFault is a test seam, nil in production: when fn returns nil and
// the call committed an audited write, the entry treats the seam's error as
// fn's, so a test fails any handler after its commit.
var afterCommitFault func() error

// withProjectCatalog runs fn on the held exclusive catalog session for projectDir.
// A write that commits and then fails the call (the read that builds the reply)
// is not a failure the client may retry: the entry turns that error into a
// *SavedNotReadError with the commit's effects. So is a panic after an audited
// commit: it is logged with its stack, the session closes as for any panic
// (catalogsession.Do), and the call returns the same error. A graphcache.ErrVerify
// (verify mode, tests only) passes unchanged. A failure with no audited commit
// passes unchanged, and a panic with none goes on.
func withProjectCatalog(projectDir string, fn func(*database.Catalog) error) (err error) {
	var held *database.Catalog
	var commit effects.Commit
	var committed bool
	defer func() {
		r := recover()
		if r == nil {
			return
		}
		if !committed {
			commit, committed = held.TakeCommit()
		}
		if !committed {
			panic(r)
		}
		log.Printf("provenencia: panic after commit rev %d: %v\n%s", commit.Revision, r, debug.Stack())
		err = &SavedNotReadError{Effects: writeEffectsProto(commit)}
	}()
	return catalogsession.Do(projectDir, func(c *database.Catalog) error {
		held = c
		c.TakeCommit()
		err := fn(c)
		commit, committed = c.TakeCommit()
		if err == nil && committed && afterCommitFault != nil {
			err = afterCommitFault()
		}
		if err == nil || !committed || errors.Is(err, graphcache.ErrVerify) {
			return err
		}
		log.Printf("provenencia: call failed after commit rev %d: %v", commit.Revision, err)
		return &SavedNotReadError{Effects: writeEffectsProto(commit)}
	})
}

// withStaged is the one stage-then-write entry point. It does the file work
// first, outside the catalog session: stage makes the request's Stages in the
// project folder Do will use (a stage that fails discards what it staged
// itself). Then fn runs on the held session with the stages' Settle deferred
// first inside it, which purges an object the write installed and did not use;
// the stages' Discard is deferred outside the session and removes any temp the
// session never reached. A client file (an attachment, a scan) is a stage func
// for withStaged; a handler never copies, hashes or decodes inside
// withProjectCatalog.
func withStaged(projectDir string, stage func(dir string) (ingest.Stages, error), fn func(*database.Catalog) error) error {
	dir, err := catalogsession.Key(projectDir)
	if err != nil {
		return err
	}
	stages, err := stage(dir)
	if err != nil {
		return err
	}
	defer stages.Discard()
	return withProjectCatalog(dir, func(c *database.Catalog) error {
		defer stages.Settle(c)
		return fn(c)
	})
}

// withStagedDepictions is withStaged with the images of the inputs' depictions
// as the stages (ingest.StageDepictions).
func withStagedDepictions(projectDir string, inputs []observations.Input, fn func(*database.Catalog) error) error {
	return withStaged(projectDir, func(dir string) (ingest.Stages, error) {
		return ingest.StageDepictions(dir, inputs)
	}, fn)
}

func parseUserID(s string) ([]byte, error) {
	s = strings.TrimSpace(s)
	if s == "" {
		return nil, errInvalidUserID
	}
	return parseID(s)
}

func parseID(s string) ([]byte, error) {
	u, err := uuid.Parse(strings.TrimSpace(s))
	if err != nil || u.Version() != 7 {
		return nil, errInvalidID
	}
	return u[:], nil
}

func optionalID(s string) ([]byte, error) {
	s = strings.TrimSpace(s)
	if s == "" {
		return nil, nil
	}
	return parseID(s)
}

// parseIDs parses a repeated id field; the first malformed id fails it. An
// empty field returns nil.
func parseIDs(raws []string) ([][]byte, error) {
	var out [][]byte
	for _, raw := range raws {
		id, err := parseID(raw)
		if err != nil {
			return nil, err
		}
		out = append(out, id)
	}
	return out, nil
}

// parseGraphLinks reads an Artifact's graph links with their presence: an
// absent message is the zero value (the default); a present one is Given, and
// an empty one means none.
func parseGraphLinks(m *engine.GraphLinks) (evidencegraphs.GraphLinks, error) {
	if m == nil {
		return evidencegraphs.GraphLinks{}, nil
	}
	ids, err := parseIDs(m.GetGraphIds())
	if err != nil {
		return evidencegraphs.GraphLinks{}, err
	}
	return evidencegraphs.GraphLinks{Given: true, IDs: ids}, nil
}

func unmarshalErr(op string, err error) error {
	return fmt.Errorf("%s: unmarshal: %w", op, err)
}
