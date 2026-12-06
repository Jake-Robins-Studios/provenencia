package database

import (
	"database/sql"
	"errors"
	"testing"
)

func TestReadRollsBack(t *testing.T) {
	c, err := Create(t.TempDir(), "Read.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	insert := func(tx *sql.Tx) error {
		_, err := tx.Exec(`INSERT INTO users (id, display_name, ref) VALUES (?, ?, ?)`,
			[]byte("0123456789abcdef"), "Ada", "USR-AAAAA")
		return err
	}
	count := func() int {
		var n int
		if err := c.db.QueryRow(`SELECT COUNT(*) FROM users`).Scan(&n); err != nil {
			t.Fatal(err)
		}
		return n
	}
	if err := c.Read(insert); err != nil {
		t.Fatal(err)
	}
	if n := count(); n != 0 {
		t.Fatalf("users after Read: %d want 0", n)
	}
	errX := errors.New("x")
	if err := c.Read(func(tx *sql.Tx) error {
		if err := insert(tx); err != nil {
			return err
		}
		return errX
	}); !errors.Is(err, errX) {
		t.Fatalf("Read error %v want %v", err, errX)
	}
	if n := count(); n != 0 {
		t.Fatalf("users after failed Read: %d want 0", n)
	}
}
