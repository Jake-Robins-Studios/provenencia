package deleteimpact

import (
	"database/sql"
	"fmt"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
)

// ParseKind maps a GetDeleteImpact kind string to a registered kind.
func ParseKind(s string) (catalogmodel.Kind, error) {
	k := catalogmodel.Kind(strings.TrimSpace(s))
	if _, ok := tableByKind(k); !ok {
		return "", ErrInvalid
	}
	return k, nil
}

// Snapshot reports Impact inside a read transaction and rolls it back.
// GetDeleteImpact is not a write, so it does not go through writes.Run.
func Snapshot(c *database.Catalog, kind catalogmodel.Kind, id []byte) (Report, error) {
	if c == nil {
		return Report{}, ErrInvalid
	}
	var out Report
	err := c.Read(func(tx *sql.Tx) (err error) {
		out, err = Impact(tx, kind, id)
		return err
	})
	if err != nil {
		return Report{}, err
	}
	return out, nil
}

// Impact reports whether id of kind can be erased and, if not, the inbound list.
func Impact(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (Report, error) {
	if tx == nil {
		return Report{}, ErrInvalid
	}
	spec, ok := tableByKind(kind)
	if !ok {
		return Report{}, ErrInvalid
	}
	if spec.Bucket == catalogmodel.BucketInfra || spec.Bucket == catalogmodel.BucketSkip {
		return Report{Allowed: false, Gate: GateInfra}, nil
	}
	if len(id) != 16 {
		return Report{}, ErrInvalid
	}

	var one int
	err := tx.QueryRow(spec.Exists, id).Scan(&one)
	if err == sql.ErrNoRows {
		return Report{Allowed: false, Gate: GateNotFound}, nil
	}
	if err != nil {
		return Report{}, err
	}

	for _, e := range extraGatesFor(kind) {
		held, err := e.Holds(tx, id)
		if err != nil {
			return Report{}, err
		}
		if held {
			return Report{Allowed: false, Gate: e.Gate}, nil
		}
	}

	groups, err := collectGroups(tx, inboundFor(kind), id)
	if err != nil {
		return Report{}, err
	}
	cascades, err := collectGroups(tx, cascadesFor(kind), id)
	if err != nil {
		return Report{}, err
	}
	if len(groups) > 0 {
		return Report{Allowed: false, Gate: GateInbound, Groups: groups, Cascades: cascades}, nil
	}
	return Report{Allowed: true, Gate: GateOK, Cascades: cascades}, nil
}

// collectGroups counts and lists each edge with rows for id; empty edges are skipped.
func collectGroups(tx *sql.Tx, edges []inboundEdge, id []byte) ([]Group, error) {
	var groups []Group
	for _, edge := range edges {
		if edge.Count == nil {
			continue
		}
		total, err := edge.Count(tx, id)
		if err != nil {
			return nil, err
		}
		if total == 0 {
			continue
		}
		g := Group{Via: edge.Via, Kind: edge.Child, Total: total}
		if edge.List != nil {
			rows, err := edge.List(tx, id, listedCap)
			if err != nil {
				return nil, err
			}
			for _, row := range rows {
				listed, err := projectListed(tx, edge.Child, row)
				if err != nil {
					return nil, err
				}
				g.Listed = append(g.Listed, listed)
			}
		}
		groups = append(groups, g)
	}
	return groups, nil
}

// ListedGroup shapes rows a domain read found into one report group, projected
// and capped as Impact lists inbound rows. Callers pass rows with ID and Ref
// set, from the query that found them.
func ListedGroup(tx *sql.Tx, via string, kind catalogmodel.Kind, rows []Listed) (Group, error) {
	if tx == nil {
		return Group{}, ErrInvalid
	}
	g := Group{Via: via, Kind: kind, Total: len(rows)}
	for i, r := range rows {
		if i == listedCap {
			break
		}
		listed, err := projectListed(tx, kind, probeRow{ID: r.ID, Ref: r.Ref})
		if err != nil {
			return Group{}, err
		}
		g.Listed = append(g.Listed, listed)
	}
	return g, nil
}

// InboundTotal is the number of rows that hold id of kind: the sum of Count
// over the edges Impact groups, without listing them. A kind with no inbound
// edge is 0. It is the "used by" count of a vocabulary row, so the number a
// list shows is the number that blocks its delete.
func InboundTotal(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (int, error) {
	if tx == nil || len(id) != 16 {
		return 0, ErrInvalid
	}
	if _, ok := tableByKind(kind); !ok {
		return 0, ErrInvalid
	}
	total := 0
	for _, edge := range inboundFor(kind) {
		if edge.Count == nil {
			continue
		}
		n, err := edge.Count(tx, id)
		if err != nil {
			return 0, err
		}
		total += n
	}
	return total, nil
}

// InboundTotals is InboundTotal for many ids of one kind: the map holds every
// id (string(id)) with its total, 0 when nothing holds it. Each edge with a
// grouped form reads all ids in one statement per batch, so a list shows its
// "used by" column in a handful of statements however many rows it has.
func InboundTotals(tx *sql.Tx, kind catalogmodel.Kind, ids [][]byte) (map[string]int, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	if _, ok := tableByKind(kind); !ok {
		return nil, ErrInvalid
	}
	out := make(map[string]int, len(ids))
	for _, id := range ids {
		if len(id) != 16 {
			return nil, ErrInvalid
		}
		out[string(id)] = 0
	}
	for _, edge := range inboundFor(kind) {
		switch {
		case edge.Totals != nil:
			got, err := edge.Totals(tx, ids)
			if err != nil {
				return nil, err
			}
			for id, n := range got {
				out[id] += n
			}
		case edge.Count != nil:
			for _, id := range ids {
				n, err := edge.Count(tx, id)
				if err != nil {
					return nil, err
				}
				out[string(id)] += n
			}
		}
	}
	return out, nil
}

// UsedBy is InboundTotal read in its own transaction: the "used by" count of
// one vocabulary row, the number that blocks its delete.
func UsedBy(c *database.Catalog, kind catalogmodel.Kind, id []byte) (int, error) {
	var out int
	err := c.Read(func(tx *sql.Tx) (err error) {
		out, err = InboundTotal(tx, kind, id)
		return err
	})
	if err != nil {
		return 0, err
	}
	return out, nil
}

// UsedByKind reports whether UsedByAll reads kind: a delete-impact kind of the
// vocabulary bucket. It is the one owner of that rule.
func UsedByKind(k catalogmodel.Kind) bool {
	spec, ok := tableByKind(k)
	return ok && spec.Bucket == catalogmodel.BucketVocab
}

// UsedByAll is UsedBy for every row of one vocabulary kind, read in one
// transaction: the map holds every id (database.UUIDString) with its delete-impact
// total, 0 when nothing holds it. A kind outside the vocabulary bucket is
// ErrInvalid, so a Source or Observation list is never read this way.
func UsedByAll(c *database.Catalog, kind catalogmodel.Kind) (map[string]int, error) {
	if !UsedByKind(kind) {
		return nil, ErrInvalid
	}
	var out map[string]int
	err := c.Read(func(tx *sql.Tx) (err error) {
		out, err = usedByAllTx(tx, kind)
		return err
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// usedByAllTx is UsedByAll on an open read transaction.
func usedByAllTx(tx *sql.Tx, kind catalogmodel.Kind) (map[string]int, error) {
	spec, _ := tableByKind(kind)
	rows, err := tx.Query(fmt.Sprintf(`SELECT %s FROM %s`, spec.PK, spec.Name))
	if err != nil {
		return nil, err
	}
	var ids [][]byte
	for rows.Next() {
		var id []byte
		if err := rows.Scan(&id); err != nil {
			rows.Close()
			return nil, err
		}
		ids = append(ids, id)
	}
	if err := rows.Close(); err != nil {
		return nil, err
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	totals, err := InboundTotals(tx, kind, ids)
	if err != nil {
		return nil, err
	}
	out := make(map[string]int, len(ids))
	for _, id := range ids {
		out[database.UUIDString(id)] = totals[string(id)]
	}
	return out, nil
}

// FillUsedBy sets each row's "used by" from one InboundTotals read: key gives a
// row's id and set stores its total. It is the tail of a vocabulary List.
func FillUsedBy[T any](tx *sql.Tx, kind catalogmodel.Kind, rows []T, key func(T) []byte, set func(*T, int)) error {
	ids := make([][]byte, len(rows))
	for i, r := range rows {
		ids[i] = key(r)
	}
	totals, err := InboundTotals(tx, kind, ids)
	if err != nil {
		return err
	}
	for i := range rows {
		set(&rows[i], totals[string(ids[i])])
	}
	return nil
}
