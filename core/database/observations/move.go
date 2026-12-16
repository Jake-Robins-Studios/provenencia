package observations

import (
	"bytes"
	"database/sql"
	"errors"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/database/depictionvalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/storedrow"
	"github.com/Jake-Robins-Studios/provenencia/core/locator"
)

const sqlMoveObservation = `UPDATE observations SET citation_id = ? WHERE id = ?`

// Move points an Observation at another Citation, keeping its id, ref, notes
// and everything that points at it. A connection row (an edge or its type
// term) moves with every connection row of its Subject on the same Citation;
// any other row moves alone. Each moved row must still sit in its Citation's
// Evidence graph, and a picture only moves to a Citation on its own page. A
// target equal to the row's Citation writes nothing. It returns the moved rows
// as stored; the caller records the returned changes.
func Move(tx *database.Tx, userID, id, citationID []byte) ([]Observation, []rowchange.Change, error) {
	if tx == nil || len(id) != 16 || len(citationID) != 16 {
		return nil, nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, nil, err
	}
	var exists int
	if err := tx.QueryRow(sqlCitationExists, citationID).Scan(&exists); err != nil {
		return nil, nil, mapMissing(err)
	}
	named, err := getRowTx(tx.Tx, id)
	if err != nil {
		return nil, nil, mapMissing(err)
	}
	ids, err := moveSet(tx.Tx, named)
	if err != nil {
		return nil, nil, err
	}

	var (
		rows    []Observation
		changes []rowchange.Change
	)
	for _, rowID := range ids {
		prev := named
		if !bytes.Equal(rowID, named.ID) {
			var err error
			prev, err = getRowTx(tx.Tx, rowID)
			if err != nil {
				return nil, nil, mapMissing(err)
			}
		}
		if bytes.Equal(prev.CitationID, citationID) {
			rows = append(rows, prev)
			continue
		}
		if err := checkMove(tx.Tx, prev, citationID); err != nil {
			return nil, nil, err
		}
		before, err := storedrow.One(tx.Tx, "observations", "id = ?", prev.ID)
		if err != nil {
			return nil, nil, err
		}
		if _, err := tx.Exec(sqlMoveObservation, citationID, prev.ID); err != nil {
			return nil, nil, err
		}
		after, err := storedrow.One(tx.Tx, "observations", "id = ?", prev.ID)
		if err != nil {
			return nil, nil, err
		}
		next := prev
		next.CitationID = append([]byte(nil), citationID...)
		if ch := storedrow.Updated(before, after); ch != nil {
			changes = append(changes, *ch)
		}
		rows = append(rows, next)
	}
	return rows, changes, nil
}

// moveSet is the ids that move with the named row: when the row is one of its
// Subject's connection rows (an edge or its type term), every connection row of
// that Subject on the same Citation; any other row is alone.
func moveSet(tx *sql.Tx, named Observation) ([][]byte, error) {
	facets, err := deleteimpact.SubjectConnectionFacets(tx, named.SubjectID)
	if err != nil {
		return nil, err
	}
	var ids [][]byte
	isFacet := false
	for _, f := range facets {
		if bytes.Equal(f.ID, named.ID) {
			isFacet = true
		}
		if bytes.Equal(f.CitationID, named.CitationID) {
			ids = append(ids, f.ID)
		}
	}
	if !isFacet {
		return [][]byte{named.ID}, nil
	}
	return ids, nil
}

// checkMove refuses a move whose row would leave its Evidence graph or whose
// picture would leave its page.
func checkMove(tx *sql.Tx, prev Observation, citationID []byte) error {
	edge, err := isEdgeTx(tx, prev.SubjectID, prev.PropertyID)
	if err != nil {
		return err
	}
	if err := requireSameGraph(tx, citationID, prev.SubjectID, prev.ValueSubjectID, edge); err != nil {
		return err
	}
	if len(prev.ValueDepictionID) == 0 {
		return nil
	}
	v, err := depictionvalues.LookupTx(tx, prev.ValueDepictionID)
	if err != nil {
		return mapMissing(err)
	}
	region := strings.TrimSpace(v.RegionJSON)
	// The region passed on the row's own Citation, so a failure on the target
	// is the target's page.
	currentArtifact, _, err := depictionCitationTx(tx, prev.CitationID, region)
	if err != nil {
		return err
	}
	targetArtifact, _, err := depictionCitationTx(tx, citationID, region)
	if errors.Is(err, locator.ErrInvalid) {
		return ErrPictureOffPage
	}
	if err != nil {
		return err
	}
	if !bytes.Equal(currentArtifact, targetArtifact) {
		return ErrPictureOffPage
	}
	return nil
}
