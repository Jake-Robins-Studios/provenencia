package effects

import (
	"bytes"
	"fmt"
	"slices"

	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbsql"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

type ghostMap map[string]map[string]any

func ghostKey(entity string, id []byte) string { return entity + ":" + string(id) }

func (g ghostMap) id(entity string, id []byte, field string) []byte {
	if g == nil {
		return nil
	}
	return uuidValue(g[ghostKey(entity, id)][field])
}

func errf(format string, args ...any) error {
	return fmt.Errorf(format, args...)
}

// AuditedTable is the catalog table an entity type's changes are for, and
// whether that table is audited (its entry is not Unaudited). An unknown entity
// type is an error.
func AuditedTable(entity string) (table string, audited bool, err error) {
	table, ok := entityTable[entity]
	if !ok {
		return "", false, errf("effects: no entry for %s", entity)
	}
	return table, !registry[table].Unaudited, nil
}

// Recorded reports whether the audit log records a change: false for a change
// marked Unaudited and for one whose table's entry is Unaudited. An unknown
// entity type is an error.
func Recorded(ch rowchange.Change) (bool, error) {
	_, audited, err := AuditedTable(ch.EntityType)
	if err != nil {
		return false, err
	}
	return audited && !ch.Unaudited, nil
}

// WithoutUnaudited drops the changes Recorded says are not recorded. An unknown
// entity type is an error. Run records and resolves the result, so a position
// written beside an audited row is stored with that revision and is not
// recorded.
func WithoutUnaudited(changes []rowchange.Change) ([]rowchange.Change, error) {
	out := make([]rowchange.Change, 0, len(changes))
	for _, ch := range changes {
		ok, err := Recorded(ch)
		if err != nil {
			return nil, err
		}
		if ok {
			out = append(out, ch)
		}
	}
	return out, nil
}

// Resolve is the whole effect of a batch: evidence graphs, keyed reads, source scopes, handles, search documents,
// the catalog-wide lists that changed, and whether structure changed.
func Resolve(q dbsql.Querier, changes []rowchange.Change) (Set, error) {
	if q == nil {
		return Set{}, errf("effects: nil tx")
	}
	changes = slices.DeleteFunc(slices.Clone(changes), func(ch rowchange.Change) bool { return ch.Unaudited })
	ghosts := ghostsFrom(changes)
	var set Set
	search := map[catalogmodel.Kind][][]byte{}
	var searchOrder []catalogmodel.Kind
	listed := map[List]bool{}
	reads := map[Read][][]byte{}
	deleted := map[string][][]byte{}
	var deletedOrder []string
	var inReply, notInReply [][]byte
	for _, ch := range changes {
		table, ok := entityTable[ch.EntityType]
		if !ok {
			return Set{}, errf("effects: no entry for %s", ch.EntityType)
		}
		eff := registry[table]
		w := &walk{q: q, ch: ch, ghosts: ghosts, table: table}
		var err error
		graphIDs, err := runPath(w, table, eff.EvidenceGraph)
		if err != nil {
			return Set{}, err
		}
		set.EvidenceGraphs = appendIDs(set.EvidenceGraphs, graphIDs)
		if eff.GraphRowsInReply {
			inReply = appendIDs(inReply, graphIDs)
		} else {
			notInReply = appendIDs(notInReply, graphIDs)
		}
		set.SourceScopes, err = appendPath(w, table, eff.SourceScope, set.SourceScopes)
		if err != nil {
			return Set{}, err
		}
		set.Handles, err = appendPath(w, table, eff.Handles, set.Handles)
		if err != nil {
			return Set{}, err
		}
		set.Relabeled, err = appendPath(w, table, eff.Relabeled, set.Relabeled)
		if err != nil {
			return Set{}, err
		}
		set.HandleScopes, err = appendPath(w, table, eff.HandleScope, set.HandleScopes)
		if err != nil {
			return Set{}, err
		}
		ids, err := runPath(w, table, eff.Deleted)
		if err != nil {
			return Set{}, err
		}
		if len(ids) > 0 {
			if _, ok := deleted[eff.Entity]; !ok {
				deletedOrder = append(deletedOrder, eff.Entity)
			}
			deleted[eff.Entity] = appendIDs(deleted[eff.Entity], ids)
		}
		for _, lp := range eff.Lists {
			ids, err := runPath(w, table, lp.Path)
			if err != nil {
				return Set{}, err
			}
			if len(ids) > 0 {
				listed[lp.List] = true
			}
		}
		if !eff.Structure.zero() {
			ids, err := runPath(w, table, eff.Structure)
			if err != nil {
				return Set{}, err
			}
			if len(ids) > 0 {
				set.Structure = true
			}
		}
		for _, r := range eff.Reads {
			ids, err := runPath(w, table, r.Path)
			if err != nil {
				return Set{}, err
			}
			if len(ids) > 0 {
				reads[r.Read] = appendIDs(reads[r.Read], ids)
			}
		}
		for _, doc := range eff.Search {
			ids, err := runPath(w, table, doc.Path)
			if err != nil {
				return Set{}, err
			}
			if len(ids) == 0 {
				continue
			}
			if _, ok := search[doc.Kind]; !ok {
				searchOrder = append(searchOrder, doc.Kind)
			}
			search[doc.Kind] = appendIDs(search[doc.Kind], ids)
		}
	}
	for _, id := range inReply {
		if !slices.ContainsFunc(notInReply, func(o []byte) bool { return bytes.Equal(o, id) }) {
			set.PatchedEvidenceGraphs = append(set.PatchedEvidenceGraphs, id)
		}
	}
	for _, l := range Lists {
		if listed[l] {
			set.Lists = append(set.Lists, l)
		}
	}
	for _, r := range Reads {
		if ids := reads[r]; len(ids) > 0 {
			set.Reads = append(set.Reads, ReadIDs{Read: r, IDs: ids})
		}
	}
	for _, entity := range deletedOrder {
		set.Deleted = append(set.Deleted, DeletedIDs{Entity: entity, IDs: deleted[entity]})
	}
	for _, kind := range searchOrder {
		set.Search = append(set.Search, SearchIDs{Kind: kind, IDs: search[kind]})
	}
	return set, nil
}

func ghostsFrom(changes []rowchange.Change) ghostMap {
	ghosts := ghostMap{}
	for _, ch := range changes {
		if ch.Action != rowchange.ActionDelete {
			continue
		}
		old := make(map[string]any, len(ch.Fields))
		for k, v := range ch.Fields {
			old[k] = v.Old
		}
		ghosts[ghostKey(ch.EntityType, ch.EntityID)] = old
	}
	return ghosts
}

func runPath(w *walk, table string, path Path) ([][]byte, error) {
	if path.zero() {
		return nil, nil
	}
	w.table = table
	return path.run(w, nil, true)
}

func appendPath(w *walk, table string, path Path, out [][]byte) ([][]byte, error) {
	ids, err := runPath(w, table, path)
	if err != nil {
		return nil, err
	}
	return appendIDs(out, ids), nil
}

func appendIDs(out, ids [][]byte) [][]byte {
	seen := map[string]struct{}{}
	for _, id := range out {
		if len(id) == 16 {
			seen[string(id)] = struct{}{}
		}
	}
	for _, id := range ids {
		if len(id) != 16 {
			continue
		}
		if _, ok := seen[string(id)]; ok {
			continue
		}
		seen[string(id)] = struct{}{}
		out = append(out, append([]byte(nil), id...))
	}
	return out
}

func sameIDs(a, b [][]byte) bool {
	if len(a) != len(b) {
		return false
	}
	for _, id := range a {
		found := false
		for _, other := range b {
			if bytes.Equal(id, other) {
				found = true
				break
			}
		}
		if !found {
			return false
		}
	}
	return true
}
