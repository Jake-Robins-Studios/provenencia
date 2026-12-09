package database

import (
	"database/sql"

	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/google/uuid"
	"github.com/mattn/go-sqlite3"
)

// driverName is the sqlite3 driver with full fsync on (macOS flushes the
// drive's cache, so a synced commit survives a power cut; off under
// PROVENENCIA_NO_SYNC) and the app's SQL functions registered on every
// connection. Migrations may call them to backfill ids; the stored
// schema must not (other tools open the file without them). In verify mode
// (graphcache.VerifyMode) a connection also counts the rows each write adds
// and removes (rowcounts.go).
const driverName = "provenencia_sqlite3"

// registered runs before any init, so migrate.go's init can open a database.
var registered = registerDriver()

func registerDriver() bool {
	sql.Register(driverName, &sqlite3.SQLiteDriver{ConnectHook: setUpConn})
	return true
}

func setUpConn(conn *sqlite3.SQLiteConn) error {
	if !noSync() {
		if _, err := conn.Exec(`PRAGMA fullfsync = ON`, nil); err != nil {
			return err
		}
	}
	if graphcache.VerifyMode() {
		if err := registerRowCounts(conn); err != nil {
			return err
		}
	}
	return conn.RegisterFunc("uuid7", newUUID7, false)
}

// newUUID7 returns a fresh UUIDv7 as the 16-byte blob catalog ids use.
func newUUID7() ([]byte, error) {
	id, err := uuid.NewV7()
	if err != nil {
		return nil, err
	}
	return id[:], nil
}
