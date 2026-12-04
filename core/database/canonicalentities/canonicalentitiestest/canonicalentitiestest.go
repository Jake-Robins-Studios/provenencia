// Package canonicalentitiestest holds shared canonical-entity fixtures for
// tests: the audited research label write.
package canonicalentitiestest

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// SetLabel runs the audited research label write on the entity and fails the
// test on error.
func SetLabel(t testing.TB, c *database.Catalog, userID, entityID []byte, label string) writes.Result {
	t.Helper()
	res, err := writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return canonicalentities.SetLabel(tx, userID, entityID, label)
	})
	if err != nil {
		t.Fatal(err)
	}
	return res
}
