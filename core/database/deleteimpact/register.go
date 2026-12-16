package deleteimpact

import (
	"database/sql"
	"fmt"
	"maps"
	"slices"
	"strings"
	"sync"

	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/namevalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/storedrow"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

type inboundEdge struct {
	Parent catalogmodel.Kind
	Via    string
	Child  catalogmodel.Kind
	Bucket catalogmodel.Bucket
	Count  func(tx *sql.Tx, parentID []byte) (int, error)
	// Totals is Count for many parents in one grouped statement per batch:
	// the count of each id that has any, keyed by string(id). Nil when the
	// edge has no single grouped form; InboundTotals then calls Count per id.
	Totals func(tx *sql.Tx, parentIDs [][]byte) (map[string]int, error)
	List   func(tx *sql.Tx, parentID []byte, limit int) ([]probeRow, error)
}

// ownedRow is how a row child is audited when a release deletes it: the entity
// type of its table and the reader of its audit row.
type ownedRow struct {
	entity string
	rowMap func(*sql.Tx, []byte) (map[string]any, error)
}

// ownedRowMaps declares the audit row of each owned row-child table, the one
// place a release learns how to record the delete of a value row it removes.
// A File is not here: releaseFile builds its change with files.RowMap. A new
// owned value table is one entry; checkOwnedPlan demands it.
var ownedRowMaps = map[string]func(*sql.Tx, []byte) (map[string]any, error){
	"date_values":      storedFields("date_values"),
	"name_values":      namevalues.RowMapTx,
	"depiction_values": storedFields("depiction_values"),
}

// storedFields reads the audit row of table's row id as the table stores it
// (storedrow); a row that is gone is sql.ErrNoRows.
func storedFields(table string) func(*sql.Tx, []byte) (map[string]any, error) {
	return func(tx *sql.Tx, id []byte) (map[string]any, error) {
		row, err := storedrow.One(tx, table, "id = ?", id)
		if err != nil {
			return nil, err
		}
		return row.Fields, nil
	}
}

// ownedPlan is what a delete needs to know about owned children, read from the
// declared catalog model: which foreign keys count as pointers at a File, which
// owned-outbound edges hang off each table, each table's primary key, and how
// each row child is audited.
type ownedPlan struct {
	pointers []catalogmodel.FK
	edges    map[string][]catalogmodel.FK
	pks      map[string]string
	rows     map[string]ownedRow
}

// ownedPlanFrom derives the plan from a foreign-key and table list and the row
// children's audit declarations. Production passes the declared model; tests
// pass their own slices, and a caller that releases nothing passes nil rows.
func ownedPlanFrom(fks []catalogmodel.FK, tables []catalogmodel.Table, rows map[string]ownedRow) *ownedPlan {
	p := &ownedPlan{edges: map[string][]catalogmodel.FK{}, pks: map[string]string{}, rows: rows}
	for _, t := range tables {
		if t.Name != "" && t.PK != "" {
			p.pks[t.Name] = t.PK
		}
	}
	for _, fk := range fks {
		if fk.Bucket == catalogmodel.BucketOwnedOutbound {
			p.edges[fk.From] = append(p.edges[fk.From], fk)
		}
		// A File's own thumbnail links belong to it; they do not keep it.
		if fk.To == "files" && !(fk.From == "file_derivatives" && fk.Column == "source_file_id") {
			p.pointers = append(p.pointers, fk)
		}
	}
	return p
}

// productionPlan is the plan for the declared model, derived once. Each entity
// comes from the effects registry; a table it does not know is an empty entity,
// which checkOwnedPlan reports.
var productionPlan = sync.OnceValue(func() *ownedPlan {
	rows := make(map[string]ownedRow, len(ownedRowMaps))
	for table, rowMap := range ownedRowMaps {
		entity, _ := effects.EntityOf(table)
		rows[table] = ownedRow{entity: entity, rowMap: rowMap}
	}
	return ownedPlanFrom(catalogmodel.FKs, catalogmodel.Tables, rows)
})

type originRule struct {
	Kind         catalogmodel.Kind
	OriginSQL    string
	PluginNever  bool
	SeededLocked bool
}

type probeRow struct {
	ID  []byte
	Ref string
}

// deletableKinds are the tables Impact looks up by primary key. The query is
// built from the matching catalogmodel.Table, so the table name and key live
// in one place. A kind with no table, or a table with no primary key, is not
// a lookup.
var deletableKinds = map[catalogmodel.Kind]bool{
	catalogmodel.KindSource:           true,
	catalogmodel.KindArtifact:         true,
	catalogmodel.KindCitation:         true,
	catalogmodel.KindObservation:      true,
	catalogmodel.KindSubject:          true,
	catalogmodel.KindEvidenceGraph:    true,
	catalogmodel.KindSourceType:       true,
	catalogmodel.KindMetadataField:    true,
	catalogmodel.KindCredibilityGrade: true,
	catalogmodel.KindSubjectType:      true,
	catalogmodel.KindProperty:         true,
	catalogmodel.KindPropertyTerm:     true,
	catalogmodel.KindFile:             true,
	catalogmodel.KindUser:             true,
	catalogmodel.KindProject:          true,
	catalogmodel.KindCanonicalEntity:  true,
}

type kindTable struct {
	catalogmodel.Table
	Exists string
}

var originRules = []originRule{
	{Kind: catalogmodel.KindSourceType, OriginSQL: `SELECT origin FROM source_types WHERE id = ?`, PluginNever: true},
	{Kind: catalogmodel.KindMetadataField, OriginSQL: `SELECT origin FROM source_metadata_fields WHERE id = ?`, PluginNever: true},
	{Kind: catalogmodel.KindProperty, OriginSQL: `SELECT origin FROM properties WHERE id = ?`, PluginNever: true, SeededLocked: true},
	{Kind: catalogmodel.KindPropertyTerm, OriginSQL: `SELECT origin FROM property_terms WHERE id = ?`, PluginNever: true, SeededLocked: true},
	{Kind: catalogmodel.KindSubjectType, OriginSQL: `SELECT origin FROM subject_types WHERE id = ?`, PluginNever: true},
	{Kind: catalogmodel.KindCredibilityGrade, OriginSQL: `SELECT origin FROM source_credibility_grades WHERE id = ?`, PluginNever: true, SeededLocked: true},
}

func isDeletableTable(t catalogmodel.Table) bool {
	spec, ok := tableByKind(t.Kind)
	return ok && spec.Name == t.Name
}

func tableByKind(kind catalogmodel.Kind) (kindTable, bool) {
	if !deletableKinds[kind] {
		return kindTable{}, false
	}
	t, ok := catalogmodel.TableOf(kind)
	if !ok || t.Name == "" || t.PK == "" {
		return kindTable{}, false
	}
	return kindTable{
		Table:  t,
		Exists: fmt.Sprintf(`SELECT 1 FROM %s WHERE %s = ?`, t.Name, t.PK),
	}, true
}

func inboundFor(kind catalogmodel.Kind) []inboundEdge {
	var out []inboundEdge
	for _, e := range inboundEdges() {
		if e.Parent == kind {
			out = append(out, e)
		}
	}
	return out
}

func inboundEdges() []inboundEdge {
	return inboundEdgeList()
}

var inboundEdgeList = sync.OnceValue(func() []inboundEdge {
	edges := []inboundEdge{
		fkEdge(catalogmodel.KindSource, "artifacts.source_id", catalogmodel.KindArtifact, "artifacts", "source_id", "ref"),
		fkEdge(catalogmodel.KindSource, "subjects.source_id", catalogmodel.KindSubject, "subjects", "source_id", "ref"),
		fkEdge(catalogmodel.KindEvidenceGraph, "subjects.graph_id", catalogmodel.KindSubject, "subjects", "graph_id", "ref"),
		fkEdge(catalogmodel.KindArtifact, "citations.artifact_id", catalogmodel.KindCitation, "citations", "artifact_id", "ref"),
		fkEdge(catalogmodel.KindCitation, "observations.citation_id", catalogmodel.KindObservation, "observations", "citation_id", "ref"),
		subjectResourceInbound(),
		fkEdge(catalogmodel.KindSubject, "observations.value_subject_id", catalogmodel.KindObservation, "observations", "value_subject_id", "ref"),
		fkEdge(catalogmodel.KindSourceType, "sources.source_type_id", catalogmodel.KindSource, "sources", "source_type_id", "ref"),
	}
	edges = append(edges, metadataFieldEdges()...)
	edges = append(edges,
		citationFormatEdge(),
		joinEdge(catalogmodel.KindCredibilityGrade, "source_credibility_assessments.credibility_grade_id", catalogmodel.KindSource,
			`SELECT COUNT(DISTINCT source_id) FROM source_credibility_assessments WHERE credibility_grade_id = ?`,
			`SELECT s.id, s.ref FROM source_credibility_assessments a
				JOIN sources s ON s.id = a.source_id
				WHERE a.credibility_grade_id = ?
				ORDER BY s.ref COLLATE NOCASE LIMIT ?`),
		fkEdge(catalogmodel.KindSubjectType, "subjects.subject_type_id", catalogmodel.KindSubject, "subjects", "subject_type_id", "ref"),
		fkEdge(catalogmodel.KindProperty, "observations.property_id", catalogmodel.KindObservation, "observations", "property_id", "ref"),
		withTotals(joinEdge(catalogmodel.KindProperty, "property_terms.property_id", catalogmodel.KindPropertyTerm,
			`SELECT COUNT(*) FROM property_terms WHERE property_id = ?`,
			`SELECT id, key FROM property_terms WHERE property_id = ? ORDER BY key COLLATE NOCASE LIMIT ?`), "property_terms", "property_id"),
		fkEdge(catalogmodel.KindPropertyTerm, "observations.value_term_id", catalogmodel.KindObservation, "observations", "value_term_id", "ref"),
		fkEdge(catalogmodel.KindFile, "artifacts.file_id", catalogmodel.KindArtifact, "artifacts", "file_id", "ref"),
		fkEdge(catalogmodel.KindSubjectType, "canonical_entities.subject_type_id", catalogmodel.KindCanonicalEntity, "canonical_entities", "subject_type_id", "ref"),
		fkEdge(catalogmodel.KindCanonicalEntity, "canonical_entities.merged_into_id", catalogmodel.KindCanonicalEntity, "canonical_entities", "merged_into_id", "ref"),
	)
	return edges
})

// metadataFieldEdges is a field's inbound probe at every metadata level, in
// catalogmodel.MetadataTables order. UNIQUE (owner, field_id) makes COUNT(*)
// the number of owners holding a value, without the DISTINCT that cannot use
// a covering index. COALESCE reads the ref because an Evidence graph's is
// nullable.
func metadataFieldEdges() []inboundEdge {
	var out []inboundEdge
	for _, e := range catalogmodel.MetadataTables {
		out = append(out, withTotals(joinEdge(catalogmodel.KindMetadataField, e.Values+".field_id", e.Kind,
			fmt.Sprintf(`SELECT COUNT(*) FROM %s WHERE field_id = ?`, e.Values),
			fmt.Sprintf(`SELECT o.id, COALESCE(o.ref, '') FROM %[1]s m
				JOIN %[2]s o ON o.id = m.%[3]s
				WHERE m.field_id = ?
				ORDER BY COALESCE(o.ref, '') COLLATE NOCASE LIMIT ?`, e.Values, e.OwnerTable, e.OwnerColumn)),
			e.Values, "field_id"))
	}
	return out
}

// extraGate is a per-kind gate Impact checks after the existence check and
// before the inbound groups: the first entry for the kind that holds refuses.
type extraGate struct {
	Kind  catalogmodel.Kind
	Gate  Gate
	Holds func(tx *sql.Tx, id []byte) (bool, error)
}

// extraGateList is the one list of gates checked before inbound, in order:
// edge-locked, last-graph, then every origin rule. A new per-kind gate is one
// entry here.
var extraGateList = sync.OnceValue(func() []extraGate {
	gates := []extraGate{
		{catalogmodel.KindObservation, GateEdgeLocked, isEdgeObservation},
		{catalogmodel.KindEvidenceGraph, GateLastGraph, isLastGraph},
	}
	for _, r := range originRules {
		gates = append(gates, extraGate{r.Kind, GateOriginLocked, originHolds(r)})
	}
	return gates
})

func extraGatesFor(kind catalogmodel.Kind) []extraGate {
	var out []extraGate
	for _, g := range extraGateList() {
		if g.Kind == kind {
			out = append(out, g)
		}
	}
	return out
}

// originHolds reports whether the row's origin locks it against delete under
// the rule.
func originHolds(r originRule) func(*sql.Tx, []byte) (bool, error) {
	return func(tx *sql.Tx, id []byte) (bool, error) {
		var origin string
		err := tx.QueryRow(r.OriginSQL, id).Scan(&origin)
		if err == sql.ErrNoRows {
			return false, nil
		}
		if err != nil {
			return false, err
		}
		origin = strings.TrimSpace(origin)
		if r.PluginNever && vocabkey.IsPluginOrigin(origin) {
			return true, nil
		}
		return r.SeededLocked && origin == vocabkey.OriginProvenencia, nil
	}
}

// isLastGraph reports whether the graph is the only one of its Source.
func isLastGraph(tx *sql.Tx, graphID []byte) (bool, error) {
	var n int
	err := tx.QueryRow(`SELECT COUNT(*) FROM evidence_graphs
		WHERE source_id = (SELECT source_id FROM evidence_graphs WHERE id = ?)`, graphID).Scan(&n)
	return n == 1, err
}

// ResourceInboundVias returns the via of every inbound resource edge, sorted:
// the keys the Swift via headings must cover.
func ResourceInboundVias() []string {
	return slices.Sorted(maps.Keys(resourceInboundVias()))
}

func resourceInboundVias() map[string]bool {
	out := map[string]bool{}
	for _, e := range inboundEdges() {
		if e.Bucket == catalogmodel.BucketResource && e.List != nil {
			out[e.Via] = true
		}
	}
	return out
}
