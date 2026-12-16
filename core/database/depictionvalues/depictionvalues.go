// Package depictionvalues stores the depiction_values rows an Observation owns:
// a region of the Citation's page and the image File Go stored from it. The
// value type, its shape check and the read rules live in the pure package
// core/depictionvalue; this package holds the queries and the join helper.
//
// A row is replaced, never rewritten: a new region always comes with a new
// image. The caller checks the region against the Citation
// (locator.ValidateDepictionRegion).
package depictionvalues

import (
	"database/sql"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
)

const (
	sqlInsert = `INSERT INTO depiction_values (id, region_json, image_file_id) VALUES (?, ?, ?)`
	sqlLookup = `SELECT region_json, image_file_id FROM depiction_values WHERE id = ?`
)

// InsertTx inserts v under id, which the caller mints (uuid.NewV7) so it can
// read the stored row back for the audit change.
func InsertTx(tx *sql.Tx, id []byte, v depictionvalue.Value) error {
	if tx == nil || len(id) != 16 {
		return depictionvalue.ErrInvalid
	}
	v.RegionJSON = strings.TrimSpace(v.RegionJSON)
	if err := depictionvalue.Validate(v); err != nil {
		return err
	}
	_, err := tx.Exec(sqlInsert, id, v.RegionJSON, v.ImageFileID)
	return err
}

// LookupTx returns the row with id, or sql.ErrNoRows.
func LookupTx(tx *sql.Tx, id []byte) (depictionvalue.Value, error) {
	if tx == nil || len(id) != 16 {
		return depictionvalue.Value{}, depictionvalue.ErrInvalid
	}
	v := depictionvalue.Value{ID: append([]byte(nil), id...)}
	if err := tx.QueryRow(sqlLookup, id).Scan(&v.RegionJSON, &v.ImageFileID); err != nil {
		return depictionvalue.Value{}, err
	}
	return v, nil
}

// FromJoin turns the columns of a join into the value to show, or nil when the
// Observation has no depiction (imageFileID empty: depiction_values.image_file_id
// is NOT NULL). The caller joins depiction_values on observations.value_depiction_id,
// citations on observations.citation_id (for the locator), and files on
// depiction_values.image_file_id (for the media type). The result has passed
// depictionvalue.Readable and shares no slice with its inputs.
func FromJoin(id []byte, region sql.NullString, imageFileID []byte, citationLocator, imageMediaType sql.NullString) *depictionvalue.Value {
	if len(imageFileID) == 0 {
		return nil
	}
	v := depictionvalue.Readable(depictionvalue.Value{
		ID:          append([]byte(nil), id...),
		RegionJSON:  region.String,
		ImageFileID: append([]byte(nil), imageFileID...),
	}, citationLocator.String, imageMediaType.String)
	return &v
}
