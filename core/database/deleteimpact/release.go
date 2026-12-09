package deleteimpact

import (
	"bytes"
	"database/sql"
	"errors"
	"fmt"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

// ownedSnapshot is the owned-outbound child ids captured while the parent still
// exists, read from the declared catalog model. releaseOwner walks them after
// the parent DELETE (looking up artifacts.file_id after the erase finds nothing).
type ownedSnapshot struct {
	root *rowSnap
}

// rowSnap is one row's owned children: each declared owned FK that held a
// value, with the child row's own snapshot when the child is a row, not a File.
type rowSnap struct {
	items []snapItem
}

type snapItem struct {
	edge    catalogmodel.FK
	childID []byte
	sub     *rowSnap // nil for a File child
}

// snapshotOwned reads owned-outbound columns on the live parent row.
// Missing parent returns ErrInvalid; after DELETE use a snapshot taken first.
func snapshotOwned(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (ownedSnapshot, error) {
	if tx == nil || len(id) != 16 {
		return ownedSnapshot{}, ErrInvalid
	}
	spec, ok := tableByKind(kind)
	if !ok {
		return ownedSnapshot{}, ErrInvalid
	}
	var one int
	err := tx.QueryRow(spec.Exists, id).Scan(&one)
	if err == sql.ErrNoRows {
		return ownedSnapshot{}, ErrInvalid
	}
	if err != nil {
		return ownedSnapshot{}, err
	}
	root, err := snapshotOwnedRow(tx, productionPlan(), spec.Name, id)
	if err != nil {
		return ownedSnapshot{}, err
	}
	return ownedSnapshot{root: root}, nil
}

// ReleaseOwner is releaseOwner on the write's Tx: it schedules the purge of any
// File released and returns the audit changes, in the order the rows went.
func ReleaseOwner(tx *database.Tx, kind catalogmodel.Kind, id []byte, parent rowchange.Change) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	r, err := releaseOwner(tx.Tx, kind, id, parent)
	if err != nil {
		return nil, err
	}
	return r.commit(tx), nil
}

// releaseOwner removes one row that owns children, audited: its facets (through
// releaseFacets), then the row itself, then the owned rows and Files it held,
// each after its parent. parent is the row's own delete change, built by the
// caller from the row it read before this call. The changes come back in that
// order: facets, parent, owned. It is the one place the order the rows went is
// decided; every Delete of a row that owns children calls it. The caller has
// already refused what Impact refuses. Does not commit.
func releaseOwner(tx *sql.Tx, kind catalogmodel.Kind, id []byte, parent rowchange.Change) (released, error) {
	if tx == nil || len(id) != 16 {
		return released{}, ErrInvalid
	}
	spec, ok := tableByKind(kind)
	if !ok {
		return released{}, ErrInvalid
	}
	out, err := releaseFacets(tx, kind, id)
	if err != nil {
		return released{}, err
	}
	snap, err := snapshotOwned(tx, kind, id)
	if err != nil {
		return released{}, err
	}
	if _, err := tx.Exec(fmt.Sprintf(`DELETE FROM %s WHERE %s = ?`, spec.Name, spec.PK), id); err != nil {
		return released{}, err
	}
	out.Changes = append(out.Changes, parent)
	owned, err := releaseOwnedSnap(tx, productionPlan(), snap.root)
	if err != nil {
		return released{}, err
	}
	out.merge(owned)
	return out, nil
}

// ReleaseReplaced releases the old child of an owned FK after an update has
// pointed the parent at a new one (or at none). column is "table.column" of a
// declared owned-outbound FK. The child is a row (read, deleted by its PK, its
// own children released after it) or a File (deleted when nothing else points
// at it). Call it after the parent row already holds the new value. It does
// nothing, and returns nil, when prevID is not a 16-byte id or equals newID.
// Otherwise it schedules the purge of any File it released and returns a delete
// change for each row and File it removed, in release order. A column that is
// not an owned FK is ErrInvalid.
func ReleaseReplaced(tx *database.Tx, column string, prevID, newID []byte) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	if len(prevID) != 16 || bytes.Equal(prevID, newID) {
		return nil, nil
	}
	r, err := releaseReplaced(tx.Tx, productionPlan(), column, prevID)
	if err != nil {
		return nil, err
	}
	return r.commit(tx), nil
}

func releaseReplaced(tx *sql.Tx, p *ownedPlan, column string, oldID []byte) (released, error) {
	if tx == nil {
		return released{}, ErrInvalid
	}
	table, col, ok := splitColumn(column)
	if !ok {
		return released{}, ErrInvalid
	}
	var edge *catalogmodel.FK
	for i := range p.edges[table] {
		if p.edges[table][i].Column == col {
			edge = &p.edges[table][i]
			break
		}
	}
	if edge == nil {
		return released{}, ErrInvalid
	}
	if len(oldID) == 0 {
		return released{}, nil
	}
	if len(oldID) != 16 {
		return released{}, ErrInvalid
	}
	item, err := snapshotEdgeChild(tx, p, *edge, oldID)
	if err != nil || item == nil {
		return released{}, err
	}
	return releaseSnapItem(tx, p, *item)
}

// snapshotOwnedRow reads the owned columns of the row in table whose key is id.
// It deletes nothing; the caller deletes the row, then calls releaseOwnedSnap.
// A row that is gone, and a NULL column, are skipped.
func snapshotOwnedRow(tx *sql.Tx, p *ownedPlan, table string, id []byte) (*rowSnap, error) {
	snap := &rowSnap{}
	pk := p.pks[table]
	if len(p.edges[table]) > 0 && pk == "" {
		return nil, fmt.Errorf("deleteimpact: %s owns children but declares no PK", table)
	}
	for _, edge := range p.edges[table] {
		var childID []byte
		err := tx.QueryRow(
			fmt.Sprintf(`SELECT %s FROM %s WHERE %s = ?`, edge.Column, table, pk), id,
		).Scan(&childID)
		if err == sql.ErrNoRows {
			return snap, nil
		}
		if err != nil {
			return nil, err
		}
		if len(childID) != 16 {
			continue
		}
		item, err := snapshotEdgeChild(tx, p, edge, append([]byte(nil), childID...))
		if err != nil {
			return nil, err
		}
		if item != nil {
			snap.items = append(snap.items, *item)
		}
	}
	return snap, nil
}

// snapshotEdgeChild captures one child. A File child needs no further reading;
// a row child is snapshotted for its own owned edges while it still exists.
func snapshotEdgeChild(tx *sql.Tx, p *ownedPlan, edge catalogmodel.FK, childID []byte) (*snapItem, error) {
	item := &snapItem{edge: edge, childID: childID}
	if edge.To == "files" {
		return item, nil
	}
	if p.pks[edge.To] == "" {
		return nil, fmt.Errorf("deleteimpact: owned child %s declares no PK", edge.To)
	}
	if _, ok := p.rows[edge.To]; !ok {
		return nil, fmt.Errorf("deleteimpact: owned child %s declares no row map", edge.To)
	}
	sub, err := snapshotOwnedRow(tx, p, edge.To, childID)
	if err != nil {
		return nil, err
	}
	item.sub = sub
	return item, nil
}

// releaseOwnedSnap releases every child a snapshot captured, in edge order,
// after the parent row is gone.
func releaseOwnedSnap(tx *sql.Tx, p *ownedPlan, snap *rowSnap) (released, error) {
	if snap == nil {
		return released{}, nil
	}
	var out released
	for _, item := range snap.items {
		r, err := releaseSnapItem(tx, p, item)
		if err != nil {
			return released{}, err
		}
		out.merge(r)
	}
	return out, nil
}

// releaseSnapItem releases one child. A row child is read, deleted, recorded,
// then its own children released after it; a row that is already gone deletes
// and records nothing.
func releaseSnapItem(tx *sql.Tx, p *ownedPlan, item snapItem) (released, error) {
	if item.edge.To == "files" {
		return releaseFile(tx, p, item.childID)
	}
	row, ok := p.rows[item.edge.To]
	if !ok {
		return released{}, fmt.Errorf("deleteimpact: owned child %s declares no row map", item.edge.To)
	}
	fields, err := row.rowMap(tx, item.childID)
	if errors.Is(err, sql.ErrNoRows) {
		return released{}, nil
	}
	if err != nil {
		return released{}, err
	}
	if _, err := tx.Exec(
		fmt.Sprintf(`DELETE FROM %s WHERE %s = ?`, item.edge.To, p.pks[item.edge.To]), item.childID,
	); err != nil {
		return released{}, err
	}
	out := released{Changes: []rowchange.Change{rowchange.Deleted(row.entity, item.childID, fields)}}
	owned, err := releaseOwnedSnap(tx, p, item.sub)
	if err != nil {
		return released{}, err
	}
	out.merge(owned)
	return out, nil
}

func splitColumn(column string) (table, col string, ok bool) {
	for i := 0; i < len(column); i++ {
		if column[i] == '.' {
			return column[:i], column[i+1:], column[:i] != "" && column[i+1:] != ""
		}
	}
	return "", "", false
}

// CountFilePointers counts the rows that still point at a File through any
// declared foreign key into files, except the File's own thumbnail links
// (file_derivatives.source_file_id). A File with a nonzero count is in use.
func CountFilePointers(tx *sql.Tx, fileID []byte) (int, error) {
	return countFilePointers(tx, productionPlan(), fileID)
}

func countFilePointers(tx *sql.Tx, p *ownedPlan, fileID []byte) (int, error) {
	if tx == nil || len(fileID) != 16 {
		return 0, ErrInvalid
	}
	total := 0
	for _, fk := range p.pointers {
		var n int
		q := fmt.Sprintf(`SELECT COUNT(*) FROM %s WHERE %s = ?`, fk.From, fk.Column)
		if err := tx.QueryRow(q, fileID).Scan(&n); err != nil {
			return 0, err
		}
		total += n
	}
	return total, nil
}

// releaseFile deletes a File nothing points at, along with its own derivative
// links, then releases each File it derived the same way. It returns the File's
// delete change and the objects of every File it deleted, the File's own first.
// A File another source's link still names keeps a nonzero pointer count and
// stays. A derived File's change comes back marked unaudited: a derived File is
// not recorded on create, so it is not on delete, and the verify-mode row count
// still sees it.
func releaseFile(tx *sql.Tx, p *ownedPlan, fileID []byte) (released, error) {
	n, err := countFilePointers(tx, p, fileID)
	if err != nil || n > 0 {
		return released{}, err
	}
	derived, err := listDerivedFileIDs(tx, fileID)
	if err != nil {
		return released{}, err
	}
	f, err := files.LookupTx(tx, fileID)
	found := err == nil
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return released{}, err
	}
	if _, err := tx.Exec(`DELETE FROM file_derivatives WHERE source_file_id = ?`, fileID); err != nil {
		return released{}, err
	}
	if _, err := tx.Exec(`DELETE FROM files WHERE id = ?`, fileID); err != nil {
		return released{}, err
	}
	var out released
	if found {
		out.Objects = append(out.Objects, files.Object{ChecksumSHA256: f.ChecksumSHA256, MediaType: f.MediaType})
		out.Changes = append(out.Changes, rowchange.Deleted("file", f.ID, files.RowMap(f)))
	}
	for _, derivedID := range derived {
		r, err := releaseFile(tx, p, derivedID)
		if err != nil {
			return released{}, err
		}
		out.Objects = append(out.Objects, r.Objects...)
		for _, ch := range r.Changes {
			out.Changes = append(out.Changes, rowchange.Unaudited(ch))
		}
	}
	return out, nil
}

func listDerivedFileIDs(tx *sql.Tx, fileID []byte) ([][]byte, error) {
	rows, err := tx.Query(
		`SELECT derived_file_id FROM file_derivatives WHERE source_file_id = ?`,
		fileID,
	)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out [][]byte
	for rows.Next() {
		var id []byte
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		if len(id) == 16 {
			out = append(out, append([]byte(nil), id...))
		}
	}
	return out, rows.Err()
}
