// Package sourcevocabtest holds the Source seed fixture for tests.
package sourcevocabtest

import (
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcevocab"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// Install writes the Source seed in one audited write, as catalog creation does.
func Install(c *database.Catalog) error {
	_, err := writes.RunChanges(c, writes.Op{Action: sourcevocab.ActionInstall}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return sourcevocab.Install(tx)
	})
	return err
}

// Append suggests a field on a type through the write pipeline, as the
// AssignTypeField handler does.
func Append(c *database.Catalog, typeID, fieldID []byte) error {
	_, err := writes.RunChanges(c, writes.Op{}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return sourcevocab.AppendSuggestion(tx, typeID, fieldID)
	})
	return err
}

// Delete removes a type's suggestion of a field through the write pipeline,
// as the RemoveTypeField handler does.
func Delete(c *database.Catalog, typeID, fieldID []byte) error {
	_, err := writes.RunChanges(c, writes.Op{}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return sourcevocab.DeleteSuggestion(tx, typeID, fieldID)
	})
	return err
}
