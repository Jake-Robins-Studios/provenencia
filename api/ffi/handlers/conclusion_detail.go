package handlers

import (
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusiondetails"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/persondetail"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"google.golang.org/protobuf/proto"
)

func GetConclusionDetail(in []byte) ([]byte, error) {
	var req engine.GetConclusionDetailRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_conclusion_detail", err)
	}
	entityID, err := parseID(req.GetEntityId())
	if err != nil {
		return nil, conclusiondetails.ErrNotFound
	}
	out := &engine.ConclusionDetail{}
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		inputs := c.Graph().PageInputs()
		d, err := conclusiondetails.ForEntity(c, entityID, inputs)
		if err != nil {
			return err
		}
		out = conclusionDetailProto(d)
		row, err := attachSummary(c, d, out, inputs)
		if err != nil {
			return err
		}
		if err := attachPictures(c, d, row, out); err != nil {
			return err
		}
		out.Inputs = pageInputsProto(inputs)
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// SetPreferredLikeness chooses a handle's gallery portrait or thumbnail
// pointer among its gallery pictures, or clears the choice (S10-39).
func SetPreferredLikeness(in []byte) ([]byte, error) {
	var req engine.SetPreferredLikenessRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("set_preferred_likeness", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	entityID, err := parseID(req.GetEntityId())
	if err != nil {
		return nil, err
	}
	var observationID []byte
	if req.GetObservationId() != "" {
		if observationID, err = parseID(req.GetObservationId()); err != nil {
			return nil, err
		}
	}
	var out *engine.SetPreferredLikenessResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "set_preferred_likeness", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetPreferredLikeness(tx, userID, entityID, observationID)
			})
		if err != nil {
			return err
		}
		out = &engine.SetPreferredLikenessResponse{Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// SetResearchLabel sets or clears a handle's research label (S17-14).
func SetResearchLabel(in []byte) ([]byte, error) {
	var req engine.SetResearchLabelRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("set_research_label", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	entityID, err := parseID(req.GetEntityId())
	if err != nil {
		return nil, err
	}
	var out *engine.SetResearchLabelResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetLabel(tx, userID, entityID, req.GetLabel())
			})
		if err != nil {
			return err
		}
		out = &engine.SetResearchLabelResponse{Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func conclusionDetailProto(d conclusiondetails.Detail) *engine.ConclusionDetail {
	out := &engine.ConclusionDetail{Entity: canonicalEntityProto(d.Entity), MemberCount: int32(d.MemberCount)}
	for _, f := range d.Fields {
		out.Fields = append(out.Fields, conclusionFieldProto(f))
	}
	return out
}

func conclusionFieldProto(f conclusiondetails.Field) *engine.ConclusionField {
	pf := &engine.ConclusionField{
		PropertyId:  database.UUIDString(f.PropertyID),
		PropertyKey: f.PropertyKey,
		Label:       f.Label,
		ValueType:   f.ValueType,
		State:       string(f.State),
		RecordCounts: &engine.FieldRecordCounts{
			Records: int32(f.RecordCounts.Records),
			Sources: int32(f.RecordCounts.Sources),
		},
	}
	for _, v := range f.Values {
		pf.Values = append(pf.Values, &engine.ReconciledValueDetail{
			Rank:          int32(v.Rank),
			Reason:        v.Reason,
			Support:       int32(v.Support),
			Against:       int32(v.Against),
			Value:         conclusionValueProto(v.Value, ""),
			PooledSupport: int32(v.PooledSupport),
		})
	}
	return pf
}

// derivedRowKinds maps a life row kind to its wire kind.
var derivedRowKinds = map[conclusiondetails.DerivedRowKind]engine.DerivedRowKind{
	conclusiondetails.DerivedRowBirthDate:  engine.DerivedRowKind_DERIVED_ROW_KIND_BIRTH_DATE,
	conclusiondetails.DerivedRowBirthPlace: engine.DerivedRowKind_DERIVED_ROW_KIND_BIRTH_PLACE,
	conclusiondetails.DerivedRowDeathDate:  engine.DerivedRowKind_DERIVED_ROW_KIND_DEATH_DATE,
	conclusiondetails.DerivedRowDeathPlace: engine.DerivedRowKind_DERIVED_ROW_KIND_DEATH_PLACE,
}

// ownerFieldProto maps one owner of a field: its entity, field and, for an
// Event, its summary, and, for a place link, its Place.
func ownerFieldProto(o conclusiondetails.OwnerField) *engine.ConclusionOwnerField {
	po := &engine.ConclusionOwnerField{Entity: canonicalEntityProto(o.Entity), Field: conclusionFieldProto(o.Field)}
	if o.Event != nil {
		po.Event = eventSummaryProto(*o.Event, nil)
	}
	if o.Place != nil {
		po.Place = chainedPlaceProto(*o.Place)
	}
	return po
}

// derivedRowsProto maps a Person's life rows, each owner with its entity,
// field and, for an Event, its summary.
func derivedRowsProto(rows []conclusiondetails.DerivedRow) []*engine.DerivedRow {
	var out []*engine.DerivedRow
	for _, r := range rows {
		pr := &engine.DerivedRow{Kind: derivedRowKinds[r.Kind]}
		for _, o := range r.Owners {
			pr.Owners = append(pr.Owners, ownerFieldProto(o))
		}
		out = append(out, pr)
	}
	return out
}

// affiliationBlocks maps a Vitals block to its wire block.
var affiliationBlocks = map[persondetail.AffiliationBlock]engine.AffiliationBlock{
	persondetail.BlockAffiliations: engine.AffiliationBlock_AFFILIATION_BLOCK_AFFILIATIONS,
	persondetail.BlockHouseholds:   engine.AffiliationBlock_AFFILIATION_BLOCK_HOUSEHOLDS,
}

// affiliationsProto maps a Person's organizations in the order given: each
// organization, its block, and its memberships' association entity, role and
// dating.
func affiliationsProto(rows []persondetail.AffiliationRow) []*engine.Affiliation {
	var out []*engine.Affiliation
	for _, r := range rows {
		pa := &engine.Affiliation{Organization: organizationSummaryProto(r.Organization), Block: affiliationBlocks[r.Block]}
		for _, m := range r.Memberships {
			pa.Memberships = append(pa.Memberships, &engine.AffiliationMembership{
				Association: canonicalEntityProto(m.Association),
				Role:        termProto(m.Role),
				Dating:      eventDatingProto(m.Dating),
			})
		}
		out = append(out, pa)
	}
	return out
}

// reconcilerOutcomeProto maps one outcome. depictionRelPath is the crop's path
// for a picture's record, "" for a field's outcome (which has no depiction).
func reconcilerOutcomeProto(o conclusiondetails.Outcome, depictionRelPath string) *engine.ReconcilerOutcomeDetail {
	po := &engine.ReconcilerOutcomeDetail{
		ObservationId:          database.UUIDString(o.ObservationID),
		ObservationRef:         o.ObservationRef,
		Reason:                 o.Reason,
		ValueRank:              int32(o.ValueRank),
		Recorded:               conclusionValueProto(o.Recorded, depictionRelPath),
		SubjectId:              database.UUIDString(o.SubjectID),
		SubjectRef:             o.SubjectRef,
		GraphId:                database.UUIDString(o.GraphID),
		CitationId:             database.UUIDString(o.CitationID),
		ArtifactId:             database.UUIDString(o.ArtifactID),
		VoteSupport:            int32(o.Vote.Support),
		VoteTotal:              int32(o.Vote.Of),
		SourceId:               database.UUIDString(o.SourceID),
		SourceTitle:            o.SourceTitle,
		CredibilityKey:         o.CredibilityKey,
		TranscriptionUncertain: o.Provenance.Uncertain,
		CredibilityOffset:      int32(o.Provenance.Credibility),
		ArtifactLabel:          o.ArtifactLabel,
		CitationLabel:          o.CitationLabel,
		ArtifactPage:           int32(o.ArtifactPage),
		PageLabel:              o.PageLabel,
		GroupRank:              int32(o.GroupRank),
		DeniedAValue:           o.DeniedAValue,
		DeniedBySourceTitle:    o.DeniedBySourceTitle,
	}
	if len(o.DeniedBy) > 0 {
		po.DeniedByObservationId = database.UUIDString(o.DeniedBy)
	}
	return po
}

// conclusionValueProto is a typed value as a ConclusionValue. A likeness's
// value is its Depiction, with depictionRelPath as its image path; every other
// caller passes "".
func conclusionValueProto(v conclusiondetails.Value, depictionRelPath string) *engine.ConclusionValue {
	switch {
	case v.Depiction != nil:
		return &engine.ConclusionValue{Kind: &engine.ConclusionValue_Depiction{Depiction: &engine.DepictionValue{
			RegionJson: v.Depiction.RegionJSON, ImageRelPath: depictionRelPath,
		}}}
	case v.Name != nil:
		return &engine.ConclusionValue{Kind: &engine.ConclusionValue_Name{Name: valuecodec.NameToProto(*v.Name)}}
	case v.Date != nil:
		return &engine.ConclusionValue{Kind: &engine.ConclusionValue_Date{Date: valuecodec.DateToProto(*v.Date)}}
	case len(v.TermID) > 0 || v.TermKey != "":
		term := &engine.ConclusionTerm{Key: v.TermKey, Label: v.TermLabel, Origin: v.TermOrigin}
		if len(v.TermID) > 0 {
			term.Id = database.UUIDString(v.TermID)
		}
		return &engine.ConclusionValue{Kind: &engine.ConclusionValue_Term{Term: term}}
	case v.HasInteger:
		return &engine.ConclusionValue{Kind: &engine.ConclusionValue_Integer{Integer: v.Integer}}
	case v.HasBoolean:
		return &engine.ConclusionValue{Kind: &engine.ConclusionValue_Boolean{Boolean: v.Boolean}}
	case v.HasText:
		return &engine.ConclusionValue{Kind: &engine.ConclusionValue_Text{Text: v.Text}}
	}
	return &engine.ConclusionValue{}
}

// attachSummary reads the handle's summary for its kind, adds the kind's detail
// extras to out, and returns the row (nil when the handle has none). The wire
// summary is set by attachPictures, with its lead picture's path.
func attachSummary(c *database.Catalog, d conclusiondetails.Detail, out *engine.ConclusionDetail, inputs *graphcache.PageInputs) (conclusionsummaries.Row, error) {
	vocab, err := c.Graph().Vocabulary()
	if err != nil {
		return nil, err
	}
	// Only a provenencia subject type has a key; any other has no summary.
	kind := vocab.TypeKeysByID()[string(d.Entity.SubjectTypeID)]
	entry, ok := summaryByKind[kind]
	if !ok {
		return nil, nil
	}
	var want conclusionsummaries.Want
	want.Add(kind, d.Entity.ID)
	rows, err := conclusionsummaries.ByIDs(c, want)
	if err != nil {
		return nil, err
	}
	row, ok := rows.Row(kind, d.Entity.ID)
	if !ok {
		return nil, nil
	}
	if entry.prepare == nil {
		return row, nil
	}
	return entry.prepare(c, d, out, row, inputs)
}

// attachPictures lists the detail's pictures with their image paths, and sets
// the summary, with its lead path, from one files read (LookupManyWithPaths) of
// the lead, the pictures' images and their Artifacts' Files. A picture whose
// path cannot be derived is still listed, with an empty path. A picture has a
// whole_file (a raster or paged Artifact File) and its whole_page when
// depictionvalue.WholeView holds of its record's region, its Artifact's File,
// which has a path, and the cited page. A nil row leaves the summary nil.
func attachPictures(c *database.Catalog, d conclusiondetails.Detail, row conclusionsummaries.Row, out *engine.ConclusionDetail) error {
	var fileIDs [][]byte
	if row != nil {
		if lead := row.LeadPicture(); len(lead) > 0 {
			fileIDs = append(fileIDs, lead)
		}
	}
	for _, l := range d.Pictures {
		fileIDs = append(fileIDs, l.ImageFileID)
		if len(l.Record.ArtifactFileID) > 0 {
			fileIDs = append(fileIDs, l.Record.ArtifactFileID)
		}
	}
	byID, paths, err := files.LookupManyWithPaths(c, fileIDs)
	if err != nil {
		return err
	}
	if row != nil {
		out.Summary = summaryByKind[row.PrimaryKind()].wire(row, paths)
	}
	for _, l := range d.Pictures {
		crop := paths[string(l.ImageFileID)]
		pd := &engine.PictureDetail{
			ImageRelPath: crop,
			Record:       reconcilerOutcomeProto(l.Record, crop),
			Preferred:    l.Preferred,
			Leads:        l.Leads,
		}
		if f, ok := byID[string(l.Record.ArtifactFileID)]; ok && paths[string(f.ID)] != "" && l.Record.Recorded.Depiction != nil {
			if page, whole := depictionvalue.WholeView(l.Record.Recorded.Depiction.RegionJSON, f.MediaType, l.Record.ArtifactPage); whole {
				pd.WholeFile = fileRefProto(f, paths[string(f.ID)])
				pd.WholePage = uint32(page)
			}
		}
		out.Pictures = append(out.Pictures, pd)
	}
	return nil
}
