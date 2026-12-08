// Package artifacts accesses the artifacts catalog table.
// Create, Update, AttachFile, and Delete run inside writes.Run and return the row changes
// that Run records.
package artifacts

import (
	"bytes"
	"database/sql"
	"errors"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sqlbatch"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/google/uuid"
)

var ErrInvalid = apperr.New(apperr.CodeArtifactsInvalid, apperr.KindUser)

// ErrInUse is returned by Delete when Citations still point at the Artifact.
var ErrInUse = apperr.New(apperr.CodeArtifactsInUse, apperr.KindConflict)

// ErrFileAlreadyAttached is returned when attaching a File to an Artifact that
// already has a primary File (first-attach only; better scan = new Artifact).
var ErrFileAlreadyAttached = apperr.New(apperr.CodeArtifactsFileAlreadyAttached, apperr.KindConflict)

const (
	sqlSourceRows = `SELECT id, source_id FROM artifacts WHERE id IN (`
	sqlSetSource  = `UPDATE artifacts SET source_id = ? WHERE source_id != ? AND id IN (`
	sqlInsert     = `INSERT INTO artifacts (id, ref, source_id, file_id, label, description)
		VALUES (?, ?, ?, ?, ?, ?)`
	sqlUpdate = `UPDATE artifacts SET label = ?, description = ?
		WHERE id = ?`
	sqlSetFile = `UPDATE artifacts SET file_id = ? WHERE id = ?`
	sqlGet     = `SELECT id, ref, source_id, file_id, label, COALESCE(description, '')
		FROM artifacts WHERE id = ?`
	sqlGetMany = `SELECT id, ref, source_id, file_id, label, COALESCE(description, '')
		FROM artifacts WHERE id IN (`
	sqlGetByRef = `SELECT id, ref, source_id, file_id, label, COALESCE(description, '')
		FROM artifacts WHERE ref = ?`
	sqlListBySource = `SELECT id, ref, source_id, file_id, label, COALESCE(description, '')
		FROM artifacts WHERE source_id = ?
		ORDER BY ref COLLATE NOCASE`
	sqlDelete         = `DELETE FROM artifacts WHERE id = ?`
	sqlExistsBySource = `SELECT 1 FROM artifacts WHERE source_id = ? LIMIT 1`
	sqlSourceExists   = `SELECT 1 FROM sources WHERE id = ?`
	sqlFileExists     = `SELECT 1 FROM files WHERE id = ?`
)

// Artifact is one artifacts row. FileID is nil when fileless.
type Artifact struct {
	ID          []byte
	Ref         string
	SourceID    []byte
	FileID      []byte
	Label       string
	Description string
}

// CreateInput is the mutable fields for a new Artifact.
type CreateInput struct {
	SourceID    []byte
	FileID      []byte // nil/empty = fileless
	Label       string
	Description string
	// Graphs says which graphs of the Source the Artifact is linked to on
	// create. The zero value is every graph; Given with no IDs is none.
	Graphs evidencegraphs.GraphLinks
}

// Create inserts an Artifact and mints ART-…. The caller records the returned
// changes. FileID empty is fileless.
func Create(tx *database.Tx, userID []byte, in CreateInput) (Artifact, []rowchange.Change, error) {
	if tx == nil {
		return Artifact{}, nil, ErrInvalid
	}
	in.Label = strings.TrimSpace(in.Label)
	in.Description = strings.TrimSpace(in.Description)
	if len(in.SourceID) != 16 || in.Label == "" {
		return Artifact{}, nil, ErrInvalid
	}
	if len(in.FileID) != 0 && len(in.FileID) != 16 {
		return Artifact{}, nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return Artifact{}, nil, err
	}

	if err := requireSource(tx.Tx, in.SourceID); err != nil {
		return Artifact{}, nil, err
	}
	if len(in.FileID) == 16 {
		if err := requireFile(tx.Tx, in.FileID); err != nil {
			return Artifact{}, nil, err
		}
	}

	id, err := uuid.NewV7()
	if err != nil {
		return Artifact{}, nil, err
	}
	idBytes := id[:]

	artRef, err := database.InsertWithRef(database.Minter(ref.PrefixArtifact), func(storedRef string) error {
		_, err := tx.Exec(sqlInsert, idBytes, storedRef, in.SourceID, database.NullBlob(in.FileID), in.Label, database.NullString(in.Description))
		return err
	})
	if errors.Is(err, database.ErrRefsExhausted) {
		return Artifact{}, nil, ErrInvalid
	}
	if err != nil {
		return Artifact{}, nil, mapConstraint(err)
	}

	fields := map[string]any{
		"id":        id.String(),
		"ref":       artRef,
		"source_id": database.UUIDString(in.SourceID),
		"label":     in.Label,
	}
	if len(in.FileID) == 16 {
		fields["file_id"] = database.UUIDString(in.FileID)
	}
	if in.Description != "" {
		fields["description"] = in.Description
	}
	linked, err := evidencegraphs.LinkArtifact(tx, userID, in.SourceID, idBytes, in.Graphs)
	if err != nil {
		return Artifact{}, nil, err
	}
	changes := append([]rowchange.Change{rowchange.Created("artifact", idBytes, fields)}, linked...)
	return Artifact{
		ID:          append([]byte(nil), idBytes...),
		Ref:         artRef,
		SourceID:    append([]byte(nil), in.SourceID...),
		FileID:      copyBlob(in.FileID),
		Label:       in.Label,
		Description: in.Description,
	}, changes, nil
}

// Update patches label and description, and, when graphs is Given, sets the
// Artifact's graph links in the same write. The caller records the returned
// changes. An unchanged row with no links given returns no changes. It never
// changes file_id (AttachFile does), so a rename does not depend on the File
// row: FileID is the Artifact's own File or empty on a fileless Artifact.
// Clearing a set file_id, giving a fileless Artifact a File, and replacing a
// set file_id with a different File are rejected (first-attach only).
func Update(tx *database.Tx, userID []byte, a Artifact, graphs evidencegraphs.GraphLinks) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	a.Label = strings.TrimSpace(a.Label)
	a.Description = strings.TrimSpace(a.Description)
	if len(a.ID) != 16 || a.Label == "" {
		return nil, ErrInvalid
	}
	if len(a.FileID) != 0 && len(a.FileID) != 16 {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}

	prev, err := getTx(tx.Tx, a.ID)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, ErrInvalid
	}
	if err != nil {
		return nil, err
	}
	switch {
	case len(prev.FileID) == 16 && len(a.FileID) == 0:
		return nil, ErrInvalid
	case len(prev.FileID) == 16 && !bytes.Equal(prev.FileID, a.FileID):
		return nil, ErrFileAlreadyAttached
	case len(prev.FileID) != 16 && len(a.FileID) != 0:
		return nil, ErrInvalid
	}

	var changes []rowchange.Change
	change := rowchange.Updated("artifact", a.ID,
		map[string]any{"label": prev.Label, "description": database.NullString(prev.Description)},
		map[string]any{"label": a.Label, "description": database.NullString(a.Description)})
	if change != nil {
		if _, err := tx.Exec(sqlUpdate, a.Label, database.NullString(a.Description), a.ID); err != nil {
			return nil, mapConstraint(err)
		}
		changes = append(changes, *change)
	}
	if graphs.Given {
		linked, err := evidencegraphs.SetArtifactGraphs(tx, userID, a.ID, graphs.IDs)
		if err != nil {
			return nil, err
		}
		changes = append(changes, linked...)
	}
	return changes, nil
}

// AttachFile sets the file_id of a fileless Artifact to an existing File, in
// the write that acts on it: the Artifact is read inside tx, so an Artifact
// that already has a File is ErrFileAlreadyAttached (first-attach only; a
// better scan is a new Artifact), a missing Artifact or File is ErrInvalid.
// The caller records the returned change.
func AttachFile(tx *database.Tx, userID, artifactID, fileID []byte) ([]rowchange.Change, error) {
	if tx == nil || len(artifactID) != 16 || len(fileID) != 16 {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}
	prev, err := getTx(tx.Tx, artifactID)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, ErrInvalid
	}
	if err != nil {
		return nil, err
	}
	if len(prev.FileID) == 16 {
		return nil, ErrFileAlreadyAttached
	}
	if err := requireFile(tx.Tx, fileID); err != nil {
		return nil, err
	}
	if _, err := tx.Exec(sqlSetFile, fileID, artifactID); err != nil {
		return nil, mapConstraint(err)
	}
	change := rowchange.Updated("artifact", artifactID,
		map[string]any{"file_id": database.UUIDJSON(prev.FileID), "label": prev.Label, "description": database.NullString(prev.Description)},
		map[string]any{"file_id": database.UUIDJSON(fileID), "label": prev.Label, "description": database.NullString(prev.Description)})
	if change == nil {
		return nil, nil
	}
	return []rowchange.Change{*change}, nil
}

// Delete erases an Artifact when no Citation points at it. File releases
// ifUnused (snapshot file_id before DELETE). Orphan object bytes are unlinked
// from AfterCommit, after Run commits, so a rollback leaves the files in place.
// Cover clear is released and audited through deleteimpact before the parent
// delete. The caller records the returned changes.
func Delete(tx *database.Tx, userID, id []byte) ([]rowchange.Change, error) {
	if tx == nil || len(id) != 16 {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}
	existing, err := getTx(tx.Tx, id)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, ErrInvalid
	}
	if err != nil {
		return nil, err
	}

	report, err := deleteimpact.Impact(tx.Tx, catalogmodel.KindArtifact, id)
	if err != nil {
		return nil, err
	}
	if err := deleteimpact.Refuse(report, deleteimpact.Codes{
		InUse: ErrInUse, NotFound: ErrInvalid,
	}); err != nil {
		return nil, err
	}

	released, err := deleteimpact.ReleaseFacets(tx, catalogmodel.KindArtifact, id)
	if err != nil {
		return nil, err
	}
	snap, err := deleteimpact.SnapshotOwned(tx.Tx, catalogmodel.KindArtifact, id)
	if err != nil {
		return nil, err
	}
	if _, err := tx.Exec(sqlDelete, id); err != nil {
		return nil, err
	}
	err = deleteimpact.ReleaseSnapshot(tx, snap)
	if err != nil {
		return nil, err
	}

	fields := map[string]any{
		"id":        database.UUIDString(id),
		"ref":       existing.Ref,
		"source_id": database.UUIDString(existing.SourceID),
		"label":     existing.Label,
	}
	if len(existing.FileID) == 16 {
		fields["file_id"] = database.UUIDString(existing.FileID)
	}
	if existing.Description != "" {
		fields["description"] = existing.Description
	}
	return append(released, rowchange.Deleted("artifact", id, fields)), nil
}

// Get returns an Artifact by id, or sql.ErrNoRows.
func Get(c *database.Catalog, id []byte) (Artifact, error) {
	db, err := c.DB()
	if err != nil {
		return Artifact{}, err
	}
	if len(id) != 16 {
		return Artifact{}, ErrInvalid
	}
	return scanArtifact(db.QueryRow(sqlGet, id))
}

// GetMany returns Artifacts keyed by id string. Missing ids are omitted.
func GetMany(c *database.Catalog, ids [][]byte) (map[string]Artifact, error) {
	ids = database.UniqueBlobIDs(ids)
	if len(ids) == 0 {
		return map[string]Artifact{}, nil
	}
	db, err := c.DB()
	if err != nil {
		return nil, err
	}
	return getMany(db, ids)
}

// GetManyTx is GetMany on an open transaction.
func GetManyTx(tx *sql.Tx, ids [][]byte) (map[string]Artifact, error) {
	return getMany(tx, database.UniqueBlobIDs(ids))
}

// getMany reads the Artifacts with the given ids, already unique; no ids runs
// no query.
func getMany(q database.Querier, ids [][]byte) (map[string]Artifact, error) {
	out := make(map[string]Artifact, len(ids))
	if len(ids) == 0 {
		return out, nil
	}
	err := sqlbatch.Query(q, sqlGetMany, `)`, nil, ids, func(rows *sql.Rows) error {
		a, err := scanArtifact(rows)
		if err != nil {
			return err
		}
		out[string(a.ID)] = a
		return nil
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// getByRef returns an Artifact by ART-… ref, or sql.ErrNoRows.
func getByRef(c *database.Catalog, artRef string) (Artifact, error) {
	db, err := c.DB()
	if err != nil {
		return Artifact{}, err
	}
	artRef = strings.TrimSpace(artRef)
	if ref.Validate(artRef) != nil {
		return Artifact{}, ErrInvalid
	}
	return scanArtifact(db.QueryRow(sqlGetByRef, artRef))
}

// ListBySource returns Artifacts for a Source, ordered by ref.
func ListBySource(c *database.Catalog, sourceID []byte) ([]Artifact, error) {
	db, err := c.DB()
	if err != nil {
		return nil, err
	}
	if len(sourceID) != 16 {
		return nil, ErrInvalid
	}
	return listBySource(db, sourceID)
}

// ListBySourceTx is ListBySource on an open transaction.
func ListBySourceTx(tx *sql.Tx, sourceID []byte) ([]Artifact, error) {
	if len(sourceID) != 16 {
		return nil, ErrInvalid
	}
	return listBySource(tx, sourceID)
}

func listBySource(q database.Querier, sourceID []byte) ([]Artifact, error) {
	rows, err := q.Query(sqlListBySource, sourceID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []Artifact
	for rows.Next() {
		a, err := scanArtifact(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, a)
	}
	return out, rows.Err()
}

// HasAnyForSource reports whether the Source has at least one Artifact (fileless counts).
func HasAnyForSource(c *database.Catalog, sourceID []byte) (bool, error) {
	db, err := c.DB()
	if err != nil {
		return false, err
	}
	if len(sourceID) != 16 {
		return false, ErrInvalid
	}
	var one int
	err = db.QueryRow(sqlExistsBySource, sourceID).Scan(&one)
	if errors.Is(err, sql.ErrNoRows) {
		return false, nil
	}
	if err != nil {
		return false, err
	}
	return true, nil
}

func scanArtifact(row database.Scanner) (Artifact, error) {
	var a Artifact
	var fileID []byte
	if err := row.Scan(&a.ID, &a.Ref, &a.SourceID, &fileID, &a.Label, &a.Description); err != nil {
		return Artifact{}, err
	}
	a.FileID = fileID
	return a, nil
}

func getTx(tx *sql.Tx, id []byte) (Artifact, error) {
	return scanArtifact(tx.QueryRow(sqlGet, id))
}

func requireSource(tx *sql.Tx, sourceID []byte) error {
	var one int
	err := tx.QueryRow(sqlSourceExists, sourceID).Scan(&one)
	if errors.Is(err, sql.ErrNoRows) {
		return ErrInvalid
	}
	return err
}

func requireFile(tx *sql.Tx, fileID []byte) error {
	var one int
	err := tx.QueryRow(sqlFileExists, fileID).Scan(&one)
	if errors.Is(err, sql.ErrNoRows) {
		return ErrInvalid
	}
	return err
}

func copyBlob(b []byte) []byte {
	if len(b) == 0 {
		return nil
	}
	return append([]byte(nil), b...)
}

func mapConstraint(err error) error {
	if database.IsConstraintViolation(err) {
		return ErrInvalid
	}
	return err
}

// SetSourceTx moves Artifacts to another Source.
// It returns one update change per row that changed, in ascending id order.
// An id with no row, a repeated id and a row already on sourceID change nothing.
// It does not check that sourceID exists: the caller has, and the foreign key
// checks at commit. Only a move changes a Source, so the caller records the
// changes inside the write that moves the whole bundle.
func SetSourceTx(tx *sql.Tx, ids [][]byte, sourceID []byte) ([]rowchange.Change, error) {
	if tx == nil || len(sourceID) != 16 {
		return nil, ErrInvalid
	}
	changes, err := database.SetSource(tx, "artifact", sqlSourceRows, sqlSetSource, ids, sourceID)
	return changes, mapConstraint(err)
}
