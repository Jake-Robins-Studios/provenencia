package dbtest

import (
	"database/sql"
	"encoding/json"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

// LatestRevision reads the newest audit revision: its action_type and every
// change in write order, with changes_json decoded into Fields.
func LatestRevision(t testing.TB, db *sql.DB) (string, []rowchange.Change) {
	t.Helper()
	var txID []byte
	var action string
	if err := db.QueryRow(`SELECT id, action_type FROM audit_transactions ORDER BY revision DESC LIMIT 1`).Scan(&txID, &action); err != nil {
		t.Fatal(err)
	}
	rows, err := db.Query(`SELECT entity_type, entity_id, action, changes_json FROM audit_changes
		WHERE audit_transaction_id = ? ORDER BY rowid`, txID)
	if err != nil {
		t.Fatal(err)
	}
	defer rows.Close()
	var out []rowchange.Change
	for rows.Next() {
		var ch rowchange.Change
		var raw string
		if err := rows.Scan(&ch.EntityType, &ch.EntityID, &ch.Action, &raw); err != nil {
			t.Fatal(err)
		}
		if err := json.Unmarshal([]byte(raw), &ch.Fields); err != nil {
			t.Fatal(err)
		}
		out = append(out, ch)
	}
	if err := rows.Err(); err != nil {
		t.Fatal(err)
	}
	return action, out
}

// EntityTypes lists the entity_type of each change, in order.
func EntityTypes(changes []rowchange.Change) []string {
	types := make([]string, len(changes))
	for i, ch := range changes {
		types[i] = ch.EntityType
	}
	return types
}

// ChangeKinds formats each change as "entity action", in order. With entities
// it keeps only the changes of those entity types; with none it keeps every change.
func ChangeKinds(changes []rowchange.Change, entities ...string) []string {
	var out []string
	for _, ch := range changes {
		if len(entities) > 0 && !slices.Contains(entities, ch.EntityType) {
			continue
		}
		out = append(out, ch.EntityType+" "+string(ch.Action))
	}
	return out
}

// Revisions counts the audit revisions written so far.
func Revisions(t testing.TB, db *sql.DB) int {
	t.Helper()
	return Count(t, db, `SELECT COUNT(*) FROM audit_transactions`)
}
