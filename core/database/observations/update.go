package observations

import (
	"database/sql"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/storedrow"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
)

const (
	sqlUpdateObservation = `UPDATE observations SET
		subject_id = ?, property_id = ?, polarity = ?,
		value_text = ?, value_integer = ?, value_boolean = ?,
		value_date_id = ?, value_name_id = ?, value_subject_id = ?, value_term_id = ?,
		value_depiction_id = ?
		WHERE id = ? AND citation_id = ?`
)

func updateOne(tx *database.Tx, citationID []byte, prev Observation, in Input) (Observation, []rowchange.Change, error) {
	polarity := stringsTrimPolarity(in.Polarity)
	if polarity != PolarityPositive && polarity != PolarityNegative {
		return Observation{}, nil, ErrInvalid
	}
	if len(in.SubjectID) != 16 || len(in.PropertyID) != 16 {
		return Observation{}, nil, ErrInvalid
	}
	var subjectTypeID []byte
	if err := tx.QueryRow(sqlSubjectType, in.SubjectID).Scan(&subjectTypeID); err != nil {
		if err == sql.ErrNoRows {
			return Observation{}, nil, ErrInvalid
		}
		return Observation{}, nil, err
	}
	var one int
	if err := tx.QueryRow(sqlBindingExists, subjectTypeID, in.PropertyID).Scan(&one); err != nil {
		if err == sql.ErrNoRows {
			return Observation{}, nil, ErrInvalid
		}
		return Observation{}, nil, err
	}
	prop, err := getPropertyTx(tx.Tx, in.PropertyID)
	if err != nil {
		return Observation{}, nil, err
	}
	if !negationAllowed(prop.ValueType, polarity) {
		return Observation{}, nil, ErrInvalid
	}
	resolved, err := resolveValue(tx.Tx, citationID, prop.ValueType, in, &prev)
	if err != nil {
		return Observation{}, nil, err
	}
	if err := requireSameGraph(tx.Tx, citationID, in.SubjectID, resolved.SubjectID, false); err != nil {
		return Observation{}, nil, err
	}

	before, err := storedrow.One(tx, "observations", "id = ?", prev.ID)
	if err != nil {
		return Observation{}, nil, err
	}
	if _, err := tx.Exec(
		sqlUpdateObservation,
		in.SubjectID,
		in.PropertyID,
		polarity,
		database.NullString(resolved.Text),
		database.NullInt64(resolved.Integer),
		database.NullBool(resolved.Boolean),
		database.NullBlob(resolved.DateID),
		database.NullBlob(resolved.NameID),
		database.NullBlob(resolved.SubjectID),
		database.NullBlob(resolved.TermID),
		database.NullBlob(resolved.DepictionID),
		prev.ID,
		citationID,
	); err != nil {
		return Observation{}, nil, err
	}
	after, err := storedrow.One(tx, "observations", "id = ?", prev.ID)
	if err != nil {
		return Observation{}, nil, err
	}
	var extra []rowchange.Change
	if in.Notes != nil {
		noteChanges, err := replaceNotes(tx.Tx, prev.ID, in.Notes)
		if err != nil {
			return Observation{}, nil, err
		}
		extra = append(extra, noteChanges...)
	}
	for _, rel := range []struct {
		column        string
		prevID, newID []byte
	}{
		{"observations.value_date_id", prev.ValueDateID, resolved.DateID},
		{"observations.value_name_id", prev.ValueNameID, resolved.NameID},
		{"observations.value_depiction_id", prev.ValueDepictionID, resolved.DepictionID},
	} {
		released, err := deleteimpact.ReleaseReplaced(tx, rel.column, rel.prevID, rel.newID)
		if err != nil {
			return Observation{}, nil, err
		}
		extra = append(extra, released...)
	}

	obs := Observation{
		ID:         append([]byte(nil), prev.ID...),
		Ref:        prev.Ref,
		CitationID: append([]byte(nil), citationID...),
		SubjectID:  append([]byte(nil), in.SubjectID...),
		PropertyID: append([]byte(nil), in.PropertyID...),
		Polarity:   polarity,
	}
	applyResolved(&obs, resolved)
	changes := extra
	changes = append(changes, resolved.ValueChanges...)
	if ch := storedrow.Updated(before, after); ch != nil {
		changes = append([]rowchange.Change{*ch}, changes...)
	}
	return obs, changes, nil
}

func stringsTrimPolarity(polarity string) string {
	polarity = strings.TrimSpace(polarity)
	if polarity == "" {
		return PolarityPositive
	}
	return polarity
}
