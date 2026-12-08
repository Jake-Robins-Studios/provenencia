package handlers

import (
	"bytes"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/identityclaims"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
)

// listedRows projects the graph's stored Observations that keep accepts, in the
// graph's ref order. Subject labels, for Observations whose value is another
// Subject, come from the graph's Subjects.
func listedRows(c *database.Catalog, eg graphcache.EvidenceGraph, keep func(graphcache.EvidenceObservation) bool) ([]observations.Listed, error) {
	var kept []graphcache.EvidenceObservation
	for _, o := range eg.Observations {
		if keep(o) {
			kept = append(kept, o)
		}
	}
	return graphfill.ListedRows(c.Graph(), graphcache.SubjectLabels(eg.Subjects), kept)
}

// listedProtosFromGraph projects stored observations. A citation id keeps
// that citation's rows, in the graph's ref order. Nil keeps every row.
func listedProtosFromGraph(c *database.Catalog, eg graphcache.EvidenceGraph, citationID []byte) ([]*engine.Observation, error) {
	rows, err := listedRows(c, eg, func(o graphcache.EvidenceObservation) bool {
		return citationID == nil || bytes.Equal(o.CitationID, citationID)
	})
	if err != nil {
		return nil, err
	}
	return listedProtos(c, rows)
}

func membershipsFromGraph(g *graphcache.Graph, eg graphcache.EvidenceGraph) ([]identityclaims.Membership, error) {
	ids := make([][]byte, 0, len(eg.Members))
	for _, m := range eg.Members {
		ids = append(ids, m.EntityID)
	}
	if err := g.Nodes(ids); err != nil {
		return nil, err
	}
	var out []identityclaims.Membership
	for _, m := range eg.Members {
		n, err := g.Node(m.EntityID)
		if err != nil {
			return nil, err
		}
		if n == nil {
			continue
		}
		out = append(out, identityclaims.Membership{
			SubjectID: m.SubjectID,
			ClaimID:   m.ClaimID,
			Kind:      m.Kind,
			Entity:    canonicalentities.FromNode(n),
		})
	}
	return out, nil
}
