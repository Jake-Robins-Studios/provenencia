package effects

import (
	"bytes"
	"fmt"
	"slices"

	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbsql"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/workcount"
)

// IDsChecked counts the ids an accumulator inspects while Resolve gathers a
// batch's rows; a guard holds it linear in the batch.
var IDsChecked = workcount.New("ids checked")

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
	search := map[catalogmodel.Kind]*idSet{}
	var searchOrder []catalogmodel.Kind
	listed := map[List]bool{}
	reads := map[Read]*idSet{}
	deleted := map[string]*idSet{}
	var deletedOrder []string
	var graphs, inReply, notInReply, sourceScopes, handles, relabeled, handleScopes idSet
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
		graphs.add(graphIDs)
		if eff.GraphRowsInReply {
			inReply.add(graphIDs)
		} else {
			notInReply.add(graphIDs)
		}
		for _, p := range []struct {
			path Path
			into *idSet
		}{{eff.SourceScope, &sourceScopes}, {eff.Handles, &handles}, {eff.Relabeled, &relabeled}, {eff.HandleScope, &handleScopes}} {
			ids, err := runPath(w, table, p.path)
			if err != nil {
				return Set{}, err
			}
			p.into.add(ids)
		}
		ids, err := runPath(w, table, eff.Deleted)
		if err != nil {
			return Set{}, err
		}
		if len(ids) > 0 {
			if _, ok := deleted[eff.Entity]; !ok {
				deletedOrder = append(deletedOrder, eff.Entity)
				deleted[eff.Entity] = &idSet{}
			}
			deleted[eff.Entity].add(ids)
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
				if reads[r.Read] == nil {
					reads[r.Read] = &idSet{}
				}
				reads[r.Read].add(ids)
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
				search[doc.Kind] = &idSet{}
			}
			search[doc.Kind].add(ids)
		}
	}
	set.EvidenceGraphs = graphs.ids
	set.SourceScopes, set.Handles, set.Relabeled, set.HandleScopes = sourceScopes.ids, handles.ids, relabeled.ids, handleScopes.ids
	for _, id := range inReply.ids {
		if _, also := notInReply.seen[string(id)]; !also {
			set.PatchedEvidenceGraphs = append(set.PatchedEvidenceGraphs, id)
		}
	}
	for _, l := range Lists {
		if listed[l] {
			set.Lists = append(set.Lists, l)
		}
	}
	for _, r := range Reads {
		if acc := reads[r]; acc != nil && len(acc.ids) > 0 {
			set.Reads = append(set.Reads, ReadIDs{Read: r, IDs: acc.ids})
		}
	}
	for _, entity := range deletedOrder {
		set.Deleted = append(set.Deleted, DeletedIDs{Entity: entity, IDs: deleted[entity].ids})
	}
	for _, kind := range searchOrder {
		set.Search = append(set.Search, SearchIDs{Kind: kind, IDs: search[kind].ids})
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

// idSet is an accumulator of 16-byte ids that keeps each once, in the order
// first added. Its seen map lives as long as the Resolve loop, so adding a
// change's ids costs the ids added, not the ids held.
type idSet struct {
	ids  [][]byte
	seen map[string]struct{}
}

func (s *idSet) add(ids [][]byte) {
	for _, id := range ids {
		IDsChecked.Add(1)
		if len(id) != 16 {
			continue
		}
		if _, ok := s.seen[string(id)]; ok {
			continue
		}
		if s.seen == nil {
			s.seen = map[string]struct{}{}
		}
		s.seen[string(id)] = struct{}{}
		s.ids = append(s.ids, append([]byte(nil), id...))
	}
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
