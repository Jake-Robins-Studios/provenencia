package handlers

import (
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
	"google.golang.org/protobuf/proto"
)

func GetWorkspaceNavCounts(in []byte) ([]byte, error) {
	var req engine.GetWorkspaceNavCountsRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_workspace_nav_counts", err)
	}
	var out *engine.GetWorkspaceNavCountsResponse
	err := withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		sourceCount, err := sources.Count(c)
		if err != nil {
			return err
		}
		out = &engine.GetWorkspaceNavCountsResponse{Sources: int32(sourceCount)}
		for _, kind := range vocabkey.PrimaryKinds() {
			section, ok := workspacelocation.ConclusionSection(kind)
			if !ok {
				continue
			}
			n, err := canonicalentities.CountByTypeKey(c, kind)
			if err != nil {
				return err
			}
			out.Conclusions = append(out.Conclusions, &engine.ConclusionCount{Section: section, Count: int32(n)})
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}
