package handlers

import (
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"google.golang.org/protobuf/proto"
)

func GetUnpromoteImpact(in []byte) ([]byte, error) {
	var req engine.GetUnpromoteImpactRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_unpromote_impact", err)
	}
	subjectID, err := parseID(req.GetSubjectId())
	if err != nil {
		return nil, err
	}
	var out *engine.GetUnpromoteImpactResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		report, err := promote.UnpromoteImpact(c, subjectID)
		if err != nil {
			return err
		}
		summaries, err := listedSummaries(c, []deleteimpact.Group{report.Deletes})
		if err != nil {
			return err
		}
		out = &engine.GetUnpromoteImpactResponse{UnpromotedBridgeSubjectIds: idStrings(report.UnpromotedBridgeSubjects)}
		if report.Deletes.Via != "" {
			out.Deletes = groupToProto(report.Deletes, summaries)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func UnpromoteSubject(in []byte) ([]byte, error) {
	var req engine.UnpromoteSubjectRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("unpromote_subject", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	subjectID, err := parseID(req.GetSubjectId())
	if err != nil {
		return nil, err
	}
	var out *engine.UnpromoteSubjectResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "unpromote_subject", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return promote.Unpromote(tx, userID, subjectID)
			})
		if err != nil {
			return err
		}
		out = &engine.UnpromoteSubjectResponse{Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func ListSubjectMemberships(in []byte) ([]byte, error) {
	var req engine.ListSubjectMembershipsRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("list_subject_memberships", err)
	}
	graphID, err := parseID(req.GetGraphId())
	if err != nil {
		return nil, err
	}
	var out *engine.ListSubjectMembershipsResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		eg, err := graphfill.EvidenceGraph(c.Graph(), graphID)
		if err != nil {
			return err
		}
		rows, err := membershipsFromGraph(c.Graph(), eg)
		if err != nil {
			return err
		}
		var w conclusionsummaries.Want
		for _, m := range rows {
			w.Add(m.Kind, m.Entity.ID)
		}
		summaries, err := conclusionsummaries.ByIDs(c, w)
		if err != nil {
			return err
		}
		out = &engine.ListSubjectMembershipsResponse{}
		for _, m := range rows {
			membership := &engine.SubjectMembership{
				SubjectId: database.UUIDString(m.SubjectID),
				ClaimId:   database.UUIDString(m.ClaimID),
				Entity:    canonicalEntityProto(m.Entity),
				Kind:      m.Kind,
				Summary:   conclusionSummaryProto(summaries, m.Kind, m.Entity.ID, nil),
			}
			if loc, ok := workspacelocation.Conclusion(m.Kind, database.UUIDString(m.Entity.ID), m.Entity.Ref, ""); ok {
				membership.Location = locationToProto(loc)
			}
			out.Memberships = append(out.Memberships, membership)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func canonicalEntityProto(e canonicalentities.Entity) *engine.CanonicalEntity {
	return &engine.CanonicalEntity{
		Id:            database.UUIDString(e.ID),
		Ref:           e.Ref,
		SubjectTypeId: database.UUIDString(e.SubjectTypeID),
		Label:         e.Label,
	}
}
