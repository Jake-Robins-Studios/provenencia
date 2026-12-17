// Package files accesses the content-addressed files catalog table.
package files

import (
	"database/sql"
	"errors"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sqlbatch"
	"github.com/Jake-Robins-Studios/provenencia/core/objectpath"
	"github.com/google/uuid"
)

var ErrInvalid = apperr.New(apperr.CodeFilesInvalid, apperr.KindUser)

const (
	sqlInsert = `INSERT INTO files (id, checksum_sha256, original_filename, media_type, byte_size)
		VALUES (?, ?, ?, ?, ?)`
	sqlLookup = `SELECT id, checksum_sha256, COALESCE(original_filename, ''), COALESCE(media_type, ''), byte_size
		FROM files WHERE id = ?`
	sqlLookupMany = `SELECT id, checksum_sha256, COALESCE(original_filename, ''), COALESCE(media_type, ''), byte_size
		FROM files WHERE id IN (`
	sqlLookupChecksum = `SELECT id, checksum_sha256, COALESCE(original_filename, ''), COALESCE(media_type, ''), byte_size
		FROM files WHERE checksum_sha256 = ?`
	sqlUpdateFilename = `UPDATE files SET original_filename = ? WHERE id = ?`
	sqlCount          = `SELECT COUNT(*) FROM files`
)

// File is one files row. Storage path is derived from ChecksumSHA256 + MediaType, not stored.
type File struct {
	ID               []byte
	ChecksumSHA256   string
	OriginalFilename string
	// MediaType is advisory content sniffing (http.DetectContentType), not a trust boundary for rendering.
	MediaType string
	ByteSize  int64
}

// StorageRelPath returns objects/{hh}/{hh}/{fullhex}{ext} for a 64-char
// lowercase hex checksum. The extension comes from the ingest allowlist; a
// media type off it returns objectpath.ErrDisallowedType (no path). Invalid
// checksums map to ErrInvalid.
func StorageRelPath(checksumHex, mediaType string) (string, error) {
	p, err := objectpath.Rel(checksumHex, mediaType)
	if errors.Is(err, objectpath.ErrInvalidChecksum) {
		return "", ErrInvalid
	}
	return p, err
}

// ReadRelPath is the read-side object path of f: what a read returns to a
// client that may open it. A File whose media type is off the allowlist, or
// whose checksum or path does not parse (a damaged or hand-edited row), has no
// path and returns "": the read hides that one file instead of failing.
// Writes and purge keep StorageRelPath, which reports the refusal.
func ReadRelPath(f File) string {
	rel, err := StorageRelPath(f.ChecksumSHA256, f.MediaType)
	if err != nil {
		return ""
	}
	return rel
}

// Lookup returns a File by id, or sql.ErrNoRows.
func Lookup(c *database.Catalog, id []byte) (File, error) {
	db, err := c.DB()
	if err != nil {
		return File{}, err
	}
	if len(id) != 16 {
		return File{}, ErrInvalid
	}
	return scanFile(db.QueryRow(sqlLookup, id))
}

// LookupTx is Lookup on an open transaction, for a write that reads a File
// before it releases it. It returns sql.ErrNoRows when no row has the id.
func LookupTx(tx *sql.Tx, id []byte) (File, error) {
	if tx == nil || len(id) != 16 {
		return File{}, ErrInvalid
	}
	return scanFile(tx.QueryRow(sqlLookup, id))
}

// RowMap is the audit row of a File: the fields of its create change and of
// its delete change. The name and the type are left out when empty.
func RowMap(f File) map[string]any {
	fields := map[string]any{
		"id":              database.UUIDString(f.ID),
		"checksum_sha256": f.ChecksumSHA256,
		"byte_size":       f.ByteSize,
	}
	if f.OriginalFilename != "" {
		fields["original_filename"] = f.OriginalFilename
	}
	if f.MediaType != "" {
		fields["media_type"] = f.MediaType
	}
	return fields
}

// LookupWithPath returns a File by id with its read path (ReadRelPath). An id
// with no row is File{ID: id} with no path and no error, so a damaged catalog
// hides one file and not the page. Errors are the database's, or ErrInvalid
// for an id that is not 16 bytes.
func LookupWithPath(c *database.Catalog, id []byte) (File, string, error) {
	f, err := Lookup(c, id)
	if errors.Is(err, sql.ErrNoRows) {
		return File{ID: id}, "", nil
	}
	if err != nil {
		return File{}, "", err
	}
	return f, ReadRelPath(f), nil
}

// LookupMany returns Files keyed by id string. Missing ids are omitted.
func LookupMany(c *database.Catalog, ids [][]byte) (map[string]File, error) {
	ids = database.UniqueBlobIDs(ids)
	out := make(map[string]File, len(ids))
	if len(ids) == 0 {
		return out, nil
	}
	db, err := c.DB()
	if err != nil {
		return nil, err
	}
	err = sqlbatch.Query(db, sqlLookupMany, `)`, nil, ids, func(rows *sql.Rows) error {
		f, err := scanFile(rows)
		if err != nil {
			return err
		}
		out[string(f.ID)] = f
		return nil
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// LookupManyWithPaths returns the Files keyed by id string, as LookupMany
// does, and the read path (ReadRelPath) of each File that has one. An id with
// no row is in neither map; a File whose media type has no path or whose path
// cannot be derived is in the first only.
func LookupManyWithPaths(c *database.Catalog, ids [][]byte) (map[string]File, map[string]string, error) {
	byID, err := LookupMany(c, ids)
	if err != nil {
		return nil, nil, err
	}
	paths := make(map[string]string, len(byID))
	for id, f := range byID {
		if rel := ReadRelPath(f); rel != "" {
			paths[id] = rel
		}
	}
	return byID, paths, nil
}

// RelPaths returns the objects/… path of each File, keyed by id string. An id
// with no row, whose media type has no path, or whose path cannot be derived,
// is omitted.
func RelPaths(c *database.Catalog, ids [][]byte) (map[string]string, error) {
	_, paths, err := LookupManyWithPaths(c, ids)
	return paths, err
}

// LookupByChecksum returns a File by SHA-256 hex, or sql.ErrNoRows.
func LookupByChecksum(c *database.Catalog, checksumHex string) (File, error) {
	db, err := c.DB()
	if err != nil {
		return File{}, err
	}
	checksumHex = strings.TrimSpace(checksumHex)
	if len(checksumHex) != 64 || !isLowerHex(checksumHex) {
		return File{}, ErrInvalid
	}
	return scanFile(db.QueryRow(sqlLookupChecksum, checksumHex))
}

// LookupByChecksumTx is LookupByChecksum on an open transaction, for a write
// that must decide reuse inside itself. It returns sql.ErrNoRows when no row
// has the checksum.
func LookupByChecksumTx(tx *sql.Tx, checksumHex string) (File, error) {
	if tx == nil {
		return File{}, ErrInvalid
	}
	checksumHex = strings.TrimSpace(checksumHex)
	if len(checksumHex) != 64 || !isLowerHex(checksumHex) {
		return File{}, ErrInvalid
	}
	return scanFile(tx.QueryRow(sqlLookupChecksum, checksumHex))
}

// Insert writes a new files row on tx. ID must be 16 bytes; checksum lowercase hex.
func Insert(tx *sql.Tx, f File) error {
	if tx == nil {
		return ErrInvalid
	}
	f.ChecksumSHA256 = strings.TrimSpace(f.ChecksumSHA256)
	f.OriginalFilename = strings.TrimSpace(f.OriginalFilename)
	f.MediaType = strings.TrimSpace(f.MediaType)
	if len(f.ID) != 16 || len(f.ChecksumSHA256) != 64 || !isLowerHex(f.ChecksumSHA256) || f.ByteSize < 0 {
		return ErrInvalid
	}
	_, err := tx.Exec(
		sqlInsert,
		f.ID,
		f.ChecksumSHA256,
		database.NullString(f.OriginalFilename),
		database.NullString(f.MediaType),
		f.ByteSize,
	)
	if err != nil {
		return mapConstraint(err)
	}
	return nil
}

// UpdateOriginalFilename sets original_filename for id on tx.
func UpdateOriginalFilename(tx *sql.Tx, id []byte, name string) error {
	if tx == nil || len(id) != 16 {
		return ErrInvalid
	}
	name = strings.TrimSpace(name)
	res, err := tx.Exec(sqlUpdateFilename, database.NullString(name), id)
	if err != nil {
		return mapConstraint(err)
	}
	n, err := res.RowsAffected()
	if err != nil {
		return err
	}
	if n == 0 {
		return sql.ErrNoRows
	}
	return nil
}

// Count returns the total number of files rows — content-addressed, so
// this is distinct files, not the (larger, per-source) artifact count.
func count(c *database.Catalog) (int, error) {
	db, err := c.DB()
	if err != nil {
		return 0, err
	}
	var n int
	if err := db.QueryRow(sqlCount).Scan(&n); err != nil {
		return 0, err
	}
	return n, nil
}

// NewID mints a UUIDv7 id for a new File row.
func NewID() ([]byte, error) {
	id, err := uuid.NewV7()
	if err != nil {
		return nil, err
	}
	return id[:], nil
}

func scanFile(row database.Scanner) (File, error) {
	var f File
	if err := row.Scan(&f.ID, &f.ChecksumSHA256, &f.OriginalFilename, &f.MediaType, &f.ByteSize); err != nil {
		return File{}, err
	}
	return f, nil
}

func isLowerHex(s string) bool {
	for i := 0; i < len(s); i++ {
		c := s[i]
		if c >= '0' && c <= '9' || c >= 'a' && c <= 'f' {
			continue
		}
		return false
	}
	return true
}

func IsUniqueConflict(err error) bool {
	return database.IsUniqueConflict(err)
}

func mapConstraint(err error) error {
	if IsUniqueConflict(err) {
		return err
	}
	if database.IsConstraint(err) {
		return ErrInvalid
	}
	return err
}
