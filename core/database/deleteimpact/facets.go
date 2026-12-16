package deleteimpact

import (
	"database/sql"
	"fmt"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/storedrow"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
)

// Facet release: research rows an official Delete removes explicitly — and
// audits — before its parent DELETE, plus optional back-pointers cleared with
// an update change before the parent DELETE (see optionalPointer). Each
// facetRelease is the single definition of one such relationship: the honesty
// test checks it against the FK, Impact reads it for Report.Cascades when
// Named, and ReleaseFacets mutates through it. The schema's ON DELETE CASCADE
// and SET NULL are only backstops: ReleaseFacets fails the delete if any row
// it owns is still there afterwards.

// ErrReleaseIncomplete means a facet release left rows its backstop would
// silently delete. It is a programming error, never a researcher outcome.
var ErrReleaseIncomplete = apperr.New(apperr.CodeDeleteImpactReleaseIncomplete, apperr.KindInternal)

// released is what releaseFacets removed for one parent.
type released struct {
	// Changes are audit rows for every removed facet, ready to append ahead of
	// the parent's own delete change in the same revision. Handles come from
	// Set.Handles of effects.Resolve on these changes, including through
	// ghosts when a claim row is already gone.
	Changes []rowchange.Change
	// Objects are the stored bytes of Files the release deleted. The exported
	// release schedules their purge with files.PurgeAfterCommit.
	Objects []files.Object
}

func (r *released) merge(o released) {
	r.Changes = append(r.Changes, o.Changes...)
	r.Objects = append(r.Objects, o.Objects...)
}

// commit schedules the purge of the Files the release deleted, after the
// write commits, and returns its audit changes. Every exported release returns
// through it, so no caller holds the objects.
func (r released) commit(tx *database.Tx) []rowchange.Change {
	files.PurgeAfterCommit(tx, r.Objects)
	return r.Changes
}

type facetRelease struct {
	Parent catalogmodel.Kind
	// Via is the FK this release covers ("child_table.fk_col"). A CASCADE FK
	// registered Audited and a BucketOptional SET NULL FK whose parent is
	// deletable must each have exactly one release.
	Via string
	// Named facets appear in Report.Cascades: Child is the listed kind, and
	// Count / List must select exactly what Release removes.
	Named bool
	Child catalogmodel.Kind
	Count func(tx *sql.Tx, parentID []byte) (int, error)
	List  func(tx *sql.Tx, parentID []byte, limit int) ([]probeRow, error)
	// Remaining counts rows still pointing at the parent after Release; it
	// must be zero. Empty only for connection-facet releases, whose leftovers
	// Impact has already refused. Required for CASCADE and optional SET NULL.
	Remaining string
	Release   func(tx *sql.Tx, parentID []byte) (released, error)
}

// ReleaseFacets removes and audits every registered facet of one parent and
// schedules the purge of any File it released, then returns the audit changes
// to prepend to the delete's own. It takes the write's Tx so no caller holds
// the objects. See releaseFacets.
func ReleaseFacets(tx *database.Tx, kind catalogmodel.Kind, id []byte) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	r, err := releaseFacets(tx.Tx, kind, id)
	if err != nil {
		return nil, err
	}
	return r.commit(tx), nil
}

// releaseFacets removes and audits every registered facet of one parent, in
// registry order. Call it inside the delete transaction, after Refuse and
// before the parent DELETE. Releases compose: a facet row that is itself a
// parent (a claim, a connection Observation) has its own facets released first.
func releaseFacets(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (released, error) {
	if tx == nil || len(id) != 16 {
		return released{}, ErrInvalid
	}
	var out released
	for _, f := range facetReleasesFor(kind) {
		r, err := f.Release(tx, id)
		if err != nil {
			return released{}, err
		}
		out.merge(r)
		if f.Remaining == "" {
			continue
		}
		var n int
		if err := tx.QueryRow(f.Remaining, id).Scan(&n); err != nil {
			return released{}, err
		}
		if n != 0 {
			return released{}, fmt.Errorf("%w: %s left %d", ErrReleaseIncomplete, f.Via, n)
		}
	}
	return out, nil
}

func facetReleasesFor(kind catalogmodel.Kind) []facetRelease {
	var out []facetRelease
	for _, f := range facetReleases() {
		if f.Parent == kind {
			out = append(out, f)
		}
	}
	return out
}

// cascadesFor is the Named facets of kind plus cascade-only edges, as non-blocking Impact edges.
func cascadesFor(kind catalogmodel.Kind) []inboundEdge {
	var out []inboundEdge
	for _, e := range cascadeEdges() {
		if e.Parent == kind {
			out = append(out, e)
		}
	}
	return out
}

// facetReleaseList is built in init: releases recurse through ReleaseFacets,
// which a package-level initializer cannot reference (initialization cycle).
var facetReleaseList []facetRelease

func init() {
	facetReleaseList = buildFacetReleases()
	cascadeEdgeList = buildCascadeEdges()
}

func facetReleases() []facetRelease { return facetReleaseList }

func buildFacetReleases() []facetRelease {
	out := []facetRelease{
		// --- Conclusion ---------------------------------------------------
		// A Subject releases every claim it has on a handle; a handle whose last
		// accepted member goes is deleted inside releaseClaim.
		{
			Parent: catalogmodel.KindSubject, Via: ViaLeavesHandle,
			Remaining: `SELECT COUNT(*) FROM identity_claims WHERE subject_id = ?`,
			Release:   releaseEach(`SELECT id FROM identity_claims WHERE subject_id = ? ORDER BY id`, releaseClaim),
		},
		{
			Parent: catalogmodel.KindCanonicalEntity, Via: "identity_claims.entity_id",
			Remaining: `SELECT COUNT(*) FROM identity_claims WHERE entity_id = ?`,
			Release:   releaseEach(`SELECT id FROM identity_claims WHERE entity_id = ? ORDER BY id`, releaseClaimRowOnly),
		},

		// --- Interpretation -------------------------------------------------
		// Edge + disambiguation Observations on a bridge Subject (not a CASCADE:
		// Impact refuses any other Observation first). Each is erased whole.
		{
			Parent: catalogmodel.KindSubject, Via: "observations.subject_id",
			Release: releaseConnectionFacets,
		},
		rowFacet(catalogmodel.KindObservation, "observation_notes", "observation_id"),
		optionalPointer(catalogmodel.KindObservation, "canonical_entities", "preferred_likeness_observation_id"),
		rowFacet(catalogmodel.KindCitation, "citation_notes", "citation_id"),
		// A link is audited under its graph's id, like the graph's own create.
		rowFacet(catalogmodel.KindArtifact, "evidence_graph_artifacts", "artifact_id"),
		optionalPointer(catalogmodel.KindArtifact, "sources", "primary_artifact_id", "cover_mode"),
		// A graph's Citations go with it, each through releaseCitation (a graph
		// with Subjects is refused first, so none has an Observation).
		{
			Parent: catalogmodel.KindEvidenceGraph, Via: ViaDeletesCitations,
			Named: true, Child: catalogmodel.KindCitation,
			Count:     countSQLFn(`SELECT COUNT(*) FROM citations WHERE graph_id = ?`),
			List:      listSQLFn(`SELECT id, ref FROM citations WHERE graph_id = ? ORDER BY ref COLLATE NOCASE LIMIT ?`),
			Remaining: `SELECT COUNT(*) FROM citations WHERE graph_id = ?`,
			Release:   releaseEach(`SELECT id FROM citations WHERE graph_id = ? ORDER BY id`, releaseCitation),
		},
		// A graph's links go with it, audited under its id.
		rowFacet(catalogmodel.KindEvidenceGraph, "evidence_graph_artifacts", "graph_id"),

		// --- Source ---------------------------------------------------------
		rowFacet(catalogmodel.KindSource, "source_notes", "source_id"),
		// Each graph goes through releaseGraph, in id order: its own facets
		// (a deletable Source's graphs hold only metadata), then its row and change.
		{
			Parent: catalogmodel.KindSource, Via: "evidence_graphs.source_id",
			Remaining: `SELECT COUNT(*) FROM evidence_graphs WHERE source_id = ?`,
			Release:   releaseEach(`SELECT id FROM evidence_graphs WHERE source_id = ? ORDER BY id`, releaseGraph),
		},
		rowFacet(catalogmodel.KindSource, "source_credibility_assessments", "source_id"),
	}
	out = append(out, metadataLevelFacets()...)
	out = append(out, []facetRelease{
		// A type's bindings are audited under the property id (subjectvocab
		// precedent), released from either parent. Subject types have no
		// delete command yet; the release is what an audited CASCADE needs.
		rowFacet(catalogmodel.KindProperty, "subject_type_properties", "property_id"),
		rowFacet(catalogmodel.KindSubjectType, "subject_type_properties", "subject_type_id"),
	}...)
	return out
}

// --- Conclusion releases ----------------------------------------------------

// releaseEach releases every row selectIDs returns for the parent id through
// one, in that order, and merges what they removed. The ids are read and the
// rows closed before the first release, which writes on the same Tx.
func releaseEach(selectIDs string, one func(*sql.Tx, []byte) (released, error)) func(*sql.Tx, []byte) (released, error) {
	return func(tx *sql.Tx, parentID []byte) (released, error) {
		rows, err := tx.Query(selectIDs, parentID)
		if err != nil {
			return released{}, err
		}
		var ids [][]byte
		for rows.Next() {
			var id []byte
			if err := rows.Scan(&id); err != nil {
				rows.Close()
				return released{}, err
			}
			ids = append(ids, id)
		}
		if err := rows.Close(); err != nil {
			return released{}, err
		}
		var out released
		for _, id := range ids {
			r, err := one(tx, id)
			if err != nil {
				return released{}, err
			}
			out.merge(r)
		}
		return out, nil
	}
}

// ReleaseClaim is releaseClaim on the write's Tx: it schedules the purge of any
// File released and returns the audit changes.
func ReleaseClaim(tx *database.Tx, claimID []byte) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	r, err := releaseClaim(tx.Tx, claimID)
	if err != nil {
		return nil, err
	}
	return r.commit(tx), nil
}

// releaseClaim removes one identity claim, audited, and deletes the handle when
// the claim was its last accepted member. Subject delete and Unpromote both call it.
func releaseClaim(tx *sql.Tx, claimID []byte) (released, error) {
	subjectID, entityID, status, out, err := releaseClaimRow(tx, claimID)
	if err != nil {
		return released{}, err
	}
	if status != claimStatusAccepted {
		return out, nil
	}
	extra, err := releaseHandleIfGone(tx, entityID, subjectID)
	if err != nil {
		return released{}, err
	}
	out.merge(extra)
	return out, nil
}

func releaseClaimRowOnly(tx *sql.Tx, claimID []byte) (released, error) {
	_, _, _, out, err := releaseClaimRow(tx, claimID)
	return out, err
}

// releaseClaimRow removes one identity claim row and its delete change without
// deleting the handle (the entity facet uses this to avoid recursion).
func releaseClaimRow(tx *sql.Tx, claimID []byte) (subjectID, entityID []byte, status string, out released, err error) {
	if tx == nil || len(claimID) != 16 {
		return nil, nil, "", released{}, ErrInvalid
	}
	var id []byte
	if err := tx.QueryRow(`SELECT id, subject_id, entity_id, status FROM identity_claims WHERE id = ?`, claimID).
		Scan(&id, &subjectID, &entityID, &status); err != nil {
		return nil, nil, "", released{}, err
	}
	row, err := storedrow.One(tx, "identity_claims", "id = ?", id)
	if err != nil {
		return nil, nil, "", released{}, err
	}
	out, err = releaseFacets(tx, catalogmodel.KindIdentityClaim, id)
	if err != nil {
		return nil, nil, "", released{}, err
	}
	if _, err := tx.Exec(`DELETE FROM identity_claims WHERE id = ?`, id); err != nil {
		return nil, nil, "", released{}, err
	}
	out.Changes = append(out.Changes, row.Deleted())
	return subjectID, entityID, status, out, nil
}

// ReleaseCitation is releaseCitation on the write's Tx: it schedules the purge
// of any File released and returns the audit changes.
func ReleaseCitation(tx *database.Tx, citationID []byte) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	r, err := releaseCitation(tx.Tx, citationID)
	if err != nil {
		return nil, err
	}
	return r.commit(tx), nil
}

// releaseCitation removes one Citation, audited: its notes (through
// releaseFacets), then the row, then the Citation's own delete change over
// every column. It is the one Citation removal; citations.Delete and a graph
// delete both call it. The caller has already refused a Citation that still has
// Observations. Does not commit.
func releaseCitation(tx *sql.Tx, citationID []byte) (released, error) {
	if tx == nil || len(citationID) != 16 {
		return released{}, ErrInvalid
	}
	return releaseRow(tx, catalogmodel.KindCitation, citationID)
}

// ReleaseGraph is releaseGraph on the write's Tx: it schedules the purge of any
// File released and returns the audit changes.
func ReleaseGraph(tx *database.Tx, graphID []byte) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	r, err := releaseGraph(tx.Tx, graphID)
	if err != nil {
		return nil, err
	}
	return r.commit(tx), nil
}

// releaseGraph removes one Evidence graph, audited: its facets (through
// releaseFacets), then the row, then the graph's own delete change over every
// column. It is the one graph removal; evidencegraphs.Delete and a Source
// delete both call it. The caller has already refused a graph that still has
// Subjects. Does not commit.
func releaseGraph(tx *sql.Tx, graphID []byte) (released, error) {
	if tx == nil || len(graphID) != 16 {
		return released{}, ErrInvalid
	}
	return releaseRow(tx, catalogmodel.KindEvidenceGraph, graphID)
}

// releaseRow removes one row of kind by id, audited whole: it reads the row
// from the kind's table (storedrow), builds its delete change, then releases
// through releaseOwner. Citation, graph and Observation removal share it. Does
// not commit.
func releaseRow(tx *sql.Tx, kind catalogmodel.Kind, id []byte) (released, error) {
	spec, ok := tableByKind(kind)
	if !ok {
		return released{}, ErrInvalid
	}
	row, err := storedrow.One(tx, spec.Name, spec.PK+" = ?", id)
	if err != nil {
		return released{}, err
	}
	return releaseOwner(tx, kind, id, row.Deleted())
}

// --- Interpretation releases ------------------------------------------------

func releaseConnectionFacets(tx *sql.Tx, subjectID []byte) (released, error) {
	rows, err := listSubjectObs(tx, subjectID)
	if err != nil {
		return released{}, err
	}
	var out released
	for _, r := range rows {
		if !isConnectionFacet(r) {
			continue
		}
		erased, err := releaseObservation(tx, r.id)
		if err != nil {
			return released{}, err
		}
		out.merge(erased)
	}
	return out, nil
}

// ReleaseObservation is releaseObservation on the write's Tx: it schedules the
// purge of any File released and returns the audit changes.
func ReleaseObservation(tx *database.Tx, id []byte) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	r, err := releaseObservation(tx.Tx, id)
	if err != nil {
		return nil, err
	}
	return r.commit(tx), nil
}

// releaseObservation removes one Observation whole: its facets, the row, and
// its owned date, name and depiction values and image File, auditing the full
// row. It is the one Observation removal; observations.Delete and a connection
// facet release both call it. The caller has already refused what Impact
// refuses. Does not commit.
func releaseObservation(tx *sql.Tx, id []byte) (released, error) {
	return releaseRow(tx, catalogmodel.KindObservation, id)
}

// --- Plain row facets -------------------------------------------------------

// metadataLevelFacets builds the facets of every metadata level, in
// catalogmodel.MetadataTables order: the value table released with its owner,
// the layout table released with its owner, and the layout table released with
// its field. Layout rows are audited under field_id (sourcemetadata
// precedent), and an owner's metadata goes with it. They come after the Source
// section: they touch tables no other facet of their kinds touches.
func metadataLevelFacets() []facetRelease {
	var out []facetRelease
	for _, e := range catalogmodel.MetadataTables {
		out = append(out,
			rowFacet(e.Kind, e.Values, e.OwnerColumn),
			rowFacet(e.Kind, e.Layout, e.OwnerColumn),
			rowFacet(catalogmodel.KindMetadataField, e.Layout, "field_id"))
	}
	return out
}

// rowFacet is a facet table whose rows are audited whole as a delete change
// recorded from the stored row (storedrow), and removed in rowid order. The
// change's entity is the table's (effects.EntityOf) and its id the table's id
// column (effects.IDColumnOf).
func rowFacet(parent catalogmodel.Kind, table, fkCol string) facetRelease {
	if _, ok := effects.EntityOf(table); !ok {
		panic("deleteimpact: rowFacet " + table + " has no effects entity")
	}
	where := fkCol + " = ?"
	deleteSQL := fmt.Sprintf(`DELETE FROM %s WHERE rowid = ?`, table)
	return facetRelease{
		Parent:    parent,
		Via:       table + "." + fkCol,
		Remaining: fmt.Sprintf(`SELECT COUNT(*) FROM %s WHERE %s = ?`, table, fkCol),
		Release: func(tx *sql.Tx, parentID []byte) (released, error) {
			found, err := storedrow.Read(tx, table, where, parentID)
			if err != nil {
				return released{}, err
			}
			var out released
			for _, r := range found {
				if _, err := tx.Exec(deleteSQL, r.RowID); err != nil {
					return released{}, err
				}
				out.Changes = append(out.Changes, r.Deleted())
			}
			return out, nil
		},
	}
}

// optionalPointer clears a BucketOptional SET NULL FK on parent delete: it
// nulls the FK and records one update change per row, read from the stored row
// before and after, so a column a trigger rewrites (cover_mode after
// sources_clear_cover_on_primary_null) is in it. keep names the columns the
// change records even when the write left them as they were.
func optionalPointer(parent catalogmodel.Kind, table, fkCol string, keep ...string) facetRelease {
	if _, ok := effects.EntityOf(table); !ok {
		panic("deleteimpact: optionalPointer " + table + " has no effects entity")
	}
	where := fkCol + " = ?"
	updateSQL := fmt.Sprintf(`UPDATE %s SET %s = NULL WHERE rowid = ?`, table, fkCol)
	return facetRelease{
		Parent:    parent,
		Via:       table + "." + fkCol,
		Remaining: fmt.Sprintf(`SELECT COUNT(*) FROM %s WHERE %s = ?`, table, fkCol),
		Release: func(tx *sql.Tx, parentID []byte) (released, error) {
			found, err := storedrow.Read(tx, table, where, parentID)
			if err != nil {
				return released{}, err
			}
			var out released
			for _, before := range found {
				if _, err := tx.Exec(updateSQL, before.RowID); err != nil {
					return released{}, err
				}
				after, err := storedrow.One(tx, table, "rowid = ?", before.RowID)
				if err != nil {
					return released{}, err
				}
				if ch := storedrow.Updated(before, after, keep...); ch != nil {
					out.Changes = append(out.Changes, *ch)
				}
			}
			return out, nil
		},
	}
}
