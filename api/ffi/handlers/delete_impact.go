package handlers

import (
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"google.golang.org/protobuf/proto"
)

func GetDeleteImpact(in []byte) ([]byte, error) {
	var req engine.GetDeleteImpactRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_delete_impact", err)
	}
	kind, err := deleteimpact.ParseKind(req.GetKind())
	if err != nil {
		return nil, err
	}
	id, err := parseID(req.GetId())
	if err != nil {
		return nil, deleteimpact.ErrInvalid
	}
	var out *engine.GetDeleteImpactResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		db, err := c.DB()
		if err != nil {
			return err
		}
		report, err := deleteimpact.Snapshot(db, kind, id)
		if err != nil {
			return err
		}
		summaries, err := listedSummaries(c, report.Groups, report.Cascades)
		if err != nil {
			return err
		}
		out = reportToProto(report, summaries)
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// GetUsedBy reads the used-by count of every row of one vocabulary kind.
func GetUsedBy(in []byte) ([]byte, error) {
	var req engine.GetUsedByRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_used_by", err)
	}
	kind, err := deleteimpact.ParseKind(req.GetKind())
	if err != nil {
		return nil, err
	}
	out := &engine.GetUsedByResponse{}
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		counts, err := deleteimpact.UsedByAll(c, kind)
		if err != nil {
			return err
		}
		for id, n := range counts {
			out.Counts = append(out.Counts, &engine.UsedByCount{Id: id, Count: int32(n)})
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// listedSummaries reads the summary of every handle row the groups list, in one
// ByIDs. A row with no PrimaryKind is not a handle and is not read.
func listedSummaries(c *database.Catalog, groups ...[]deleteimpact.Group) (conclusionsummaries.Summaries, error) {
	var w conclusionsummaries.Want
	for _, gs := range groups {
		for _, g := range gs {
			for _, item := range g.Listed {
				if item.PrimaryKind != "" {
					w.Add(item.PrimaryKind, item.ID)
				}
			}
		}
	}
	return conclusionsummaries.ByIDs(c, w)
}

func reportToProto(r deleteimpact.Report, s conclusionsummaries.Summaries) *engine.GetDeleteImpactResponse {
	out := &engine.GetDeleteImpactResponse{
		Allowed: r.Allowed,
		Gate:    gateToProto(r.Gate),
	}
	out.Groups = groupsToProto(r.Groups, s)
	out.Cascades = groupsToProto(r.Cascades, s)
	return out
}

func groupsToProto(groups []deleteimpact.Group, s conclusionsummaries.Summaries) []*engine.DeleteImpactGroup {
	var out []*engine.DeleteImpactGroup
	for _, g := range groups {
		out = append(out, groupToProto(g, s))
	}
	return out
}

func groupToProto(g deleteimpact.Group, s conclusionsummaries.Summaries) *engine.DeleteImpactGroup {
	pg := &engine.DeleteImpactGroup{
		Via:   g.Via,
		Kind:  string(g.Kind),
		Total: int32(g.Total),
	}
	for _, item := range g.Listed {
		pg.Listed = append(pg.Listed, &engine.DeleteImpactListed{
			Id:       database.UUIDString(item.ID),
			Ref:      item.Ref,
			Title:    item.Title,
			Location: locationToProto(item.Location),
			Summary:  conclusionSummaryProto(s, item.PrimaryKind, item.ID, nil),
		})
	}
	return pg
}

func gateToProto(g deleteimpact.Gate) engine.DeleteImpactGate {
	switch g {
	case deleteimpact.GateOK:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_OK
	case deleteimpact.GateInbound:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_INBOUND
	case deleteimpact.GateNotFound:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_NOT_FOUND
	case deleteimpact.GateEdgeLocked:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_EDGE_LOCKED
	case deleteimpact.GateInfra:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_INFRA
	case deleteimpact.GateOriginLocked:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_ORIGIN_LOCKED
	case deleteimpact.GateLastGraph:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_LAST_GRAPH
	default:
		return engine.DeleteImpactGate_DELETE_IMPACT_GATE_UNSPECIFIED
	}
}
