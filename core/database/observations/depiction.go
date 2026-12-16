package observations

import (
	"database/sql"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/database/depictionvalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/storedrow"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/locator"
	"github.com/google/uuid"
)

// StagedFile is an image already checked and re-encoded by Go and not yet
// stored. *ingest.Staged satisfies it. The write calls InsertTx inside its
// own transaction; every decode and disk write happened before the write began.
type StagedFile interface {
	InsertTx(tx *sql.Tx) (files.File, []rowchange.Change, error)
}

// DepictionInput is the value of a depiction Property: a region of the
// Citation's page and the image of it. A caller sets
// RegionJSON and ImagePath; ingest.StageDepictions (withStagedDepictions, before the catalog session) reads ImagePath and sets
// Image. The write never reads ImagePath.
type DepictionInput struct {
	RegionJSON string
	ImagePath  string
	Image      StagedFile
}

const sqlCitationArtifactFile = `SELECT c.artifact_id, a.file_id, c.locator_json
	FROM citations c JOIN artifacts a ON a.id = c.artifact_id
	WHERE c.id = ?`

// depictionCitationTx reads a Citation's Artifact and the Artifact's image
// file and checks the region against the Citation's locator. A missing
// Citation or an Artifact with no file is ErrInvalid; a region off the
// Citation's page is the locator's error.
func depictionCitationTx(tx *sql.Tx, citationID []byte, regionJSON string) (artifactID, fileID []byte, err error) {
	var locatorJSON string
	if err := tx.QueryRow(sqlCitationArtifactFile, citationID).Scan(&artifactID, &fileID, &locatorJSON); err != nil {
		if err == sql.ErrNoRows {
			return nil, nil, ErrInvalid
		}
		return nil, nil, err
	}
	if len(fileID) != 16 {
		return nil, nil, ErrInvalid
	}
	if err := locator.ValidateDepictionRegion(regionJSON, locatorJSON); err != nil {
		return nil, nil, err
	}
	return artifactID, fileID, nil
}

// resolveDepiction stores a depiction value for a Citation: it checks the
// region against the Citation's locator, stores the staged image, and inserts
// the value row.
func resolveDepiction(tx *sql.Tx, citationID []byte, d *DepictionInput) (resolvedValue, error) {
	if d == nil || d.Image == nil {
		return resolvedValue{}, ErrInvalid
	}
	d.RegionJSON = strings.TrimSpace(d.RegionJSON)
	if _, _, err := depictionCitationTx(tx, citationID, d.RegionJSON); err != nil {
		return resolvedValue{}, err
	}
	file, fileChanges, err := d.Image.InsertTx(tx)
	if err != nil {
		return resolvedValue{}, err
	}
	v := depictionvalue.Value{RegionJSON: d.RegionJSON, ImageFileID: file.ID}
	minted, err := uuid.NewV7()
	if err != nil {
		return resolvedValue{}, err
	}
	id := minted[:]
	created, err := storedrow.Create(tx, "depiction_values", "id = ?", []any{id}, func() error {
		return depictionvalues.InsertTx(tx, id, v)
	})
	if err != nil {
		return resolvedValue{}, err
	}
	changes := append(fileChanges, created)
	return resolvedValue{DepictionID: id, ValueChanges: changes}, nil
}
