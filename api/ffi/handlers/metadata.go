package handlers

import (
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"google.golang.org/protobuf/proto"
)

// parseOwner reads a metadata owner off the wire. An absent message is
// sourcemetadata.ErrInvalid; the id must be a UUIDv7; the level is copied as
// given and refused by sourcemetadata when it holds no metadata.
func parseOwner(o *engine.MetadataOwner) (sourcemetadata.Owner, error) {
	if o == nil {
		return sourcemetadata.Owner{}, sourcemetadata.ErrInvalid
	}
	id, err := parseID(o.GetId())
	if err != nil {
		return sourcemetadata.Owner{}, err
	}
	return sourcemetadata.Owner{Level: vocabkey.Level(o.GetLevel()), ID: id}, nil
}

// parseDraft reads a metadata draft off the wire. An absent message is nil
// (no metadata change); a present one, empty included, is the draft the owner's
// stored values become. A malformed field id is request.invalid_id before any
// write.
func parseDraft(d *engine.MetadataDraft) (*sourcemetadata.Draft, error) {
	if d == nil {
		return nil, nil
	}
	out := &sourcemetadata.Draft{}
	for _, v := range d.GetValues() {
		id, err := parseID(v.GetFieldId())
		if err != nil {
			return nil, err
		}
		out.Values = append(out.Values, sourcemetadata.Input{FieldID: id, ValueText: v.GetValueText(), Mark: parseValueMark(v.GetMark())})
	}
	for _, l := range d.GetLayout() {
		id, err := parseID(l.GetFieldId())
		if err != nil {
			return nil, err
		}
		out.Layout = append(out.Layout, sourcemetadata.LayoutRow{FieldID: id, SortOrder: int(l.GetSortOrder()), Dismissed: l.GetDismissed()})
	}
	return out, nil
}

// applyDraft saves a draft on the owner inside the caller's write: no changes
// for an absent draft, else sourcemetadata.Apply.
func applyDraft(tx *database.Tx, userID []byte, owner sourcemetadata.Owner, d *sourcemetadata.Draft) ([]rowchange.Change, error) {
	if d == nil {
		return nil, nil
	}
	return sourcemetadata.Apply(tx, userID, owner, *d)
}

// boardsProto is each owner's board as wire boards, in the order of owners
// (sourcemetadata.ListWorkspaces' boards, index-aligned).
func boardsProto(owners []sourcemetadata.Owner, boards []sourcemetadata.Board) []*engine.MetadataBoard {
	out := make([]*engine.MetadataBoard, len(owners))
	for i, o := range owners {
		out[i] = &engine.MetadataBoard{OwnerId: database.UUIDString(o.ID), Entries: metadataEntriesProto(boards[i].Entries)}
	}
	return out
}

func SetMetadata(in []byte) ([]byte, error) {
	var req engine.SetMetadataRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("set_metadata", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	owner, err := parseOwner(req.GetOwner())
	if err != nil {
		return nil, err
	}
	fieldID, err := parseID(req.GetFieldId())
	if err != nil {
		return nil, err
	}
	var out *engine.SetMetadataResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		_, wrote, err := writes.Run(c, writes.Op{Action: "update_metadata", UserID: userID},
			func(tx *database.Tx) (sourcemetadata.Row, []rowchange.Change, error) {
				return sourcemetadata.Set(tx, userID, owner, sourcemetadata.Input{
					FieldID:   fieldID,
					ValueText: req.GetValueText(),
					Mark:      parseValueMark(req.GetMark()),
				})
			})
		if err != nil {
			return err
		}
		entries, err := ownerBoardProto(c, owner)
		if err != nil {
			return err
		}
		out = &engine.SetMetadataResponse{Effects: writeEffectsProto(wrote), Metadata: entries}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func ClearMetadata(in []byte) ([]byte, error) {
	var req engine.ClearMetadataRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("clear_metadata", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	owner, err := parseOwner(req.GetOwner())
	if err != nil {
		return nil, err
	}
	fieldID, err := parseID(req.GetFieldId())
	if err != nil {
		return nil, err
	}
	var out *engine.ClearMetadataResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "update_metadata", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return sourcemetadata.Clear(tx, userID, owner, fieldID)
			})
		if err != nil {
			return err
		}
		entries, err := ownerBoardProto(c, owner)
		if err != nil {
			return err
		}
		out = &engine.ClearMetadataResponse{Effects: writeEffectsProto(wrote), Metadata: entries}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func DismissMetadataSuggestion(in []byte) ([]byte, error) {
	var req engine.DismissMetadataSuggestionRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("dismiss_metadata_suggestion", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	owner, err := parseOwner(req.GetOwner())
	if err != nil {
		return nil, err
	}
	fieldID, err := parseID(req.GetFieldId())
	if err != nil {
		return nil, err
	}
	var out *engine.DismissMetadataSuggestionResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "dismiss_metadata_suggestion", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return sourcemetadata.DismissSuggestion(tx, userID, owner, fieldID)
			})
		if err != nil {
			return err
		}
		entries, err := ownerBoardProto(c, owner)
		if err != nil {
			return err
		}
		out = &engine.DismissMetadataSuggestionResponse{Effects: writeEffectsProto(wrote), Metadata: entries}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func ReorderMetadata(in []byte) ([]byte, error) {
	var req engine.ReorderMetadataRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("reorder_metadata", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	owner, err := parseOwner(req.GetOwner())
	if err != nil {
		return nil, err
	}
	fieldIDs, err := parseIDs(req.GetFieldIds())
	if err != nil {
		return nil, err
	}
	var out *engine.ReorderMetadataResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "reorder_metadata", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return sourcemetadata.Reorder(tx, userID, owner, fieldIDs)
			})
		if err != nil {
			return err
		}
		entries, err := ownerBoardProto(c, owner)
		if err != nil {
			return err
		}
		out = &engine.ReorderMetadataResponse{Effects: writeEffectsProto(wrote), Metadata: entries}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// GetMetadataBoard reads one owner's board: its type's suggestions at its
// level plus extras, by its layout. A missing owner is sourcemetadata.invalid.
func GetMetadataBoard(in []byte) ([]byte, error) {
	var req engine.GetMetadataBoardRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_metadata_board", err)
	}
	owner, err := parseOwner(req.GetOwner())
	if err != nil {
		return nil, err
	}
	var out *engine.GetMetadataBoardResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		entries, err := ownerBoardProto(c, owner)
		if err != nil {
			return err
		}
		out = &engine.GetMetadataBoardResponse{Board: &engine.MetadataBoard{
			OwnerId: database.UUIDString(owner.ID),
			Entries: entries,
		}}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// GetDraftMetadataBoard reads the board a sheet shows for an owner it is
// creating or editing, with the draft the sheet holds. Add mode names the owners
// directly above a new owner (a new Artifact's or graph's Source; a new
// Citation's graph and Artifact); edit mode names the existing owner, whose row
// names what is above it. A level with none above it (Source) is either an
// existing owner or a new Source, for which the request names its type, the
// Source whose metadata it starts from, if any, and the date the sheet holds;
// the draft is laid over that Source's metadata and the reply carries what the
// type asks of the date. The Source type's suggestions, then the fields its
// citation formats head at the level, each with its requirement and what it
// inherits, annotated against the owner's stored values with the draft laid over
// them as Apply would save it; an absent draft leaves them as they are. A parent
// or owner that does not exist, parents that do not match the level's ups, an
// owner with parents, an owner whose level is not level, a new Source at a
// level with one above it, a new Source with no type, a type or seed that does
// not exist, a Source level with neither an owner nor a new Source, or a draft
// Apply would refuse is sourcemetadata.invalid.
func GetDraftMetadataBoard(in []byte) ([]byte, error) {
	var req engine.GetDraftMetadataBoardRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_draft_metadata_board", err)
	}
	board := sourcemetadata.DraftBoard{Level: vocabkey.Level(req.GetLevel())}
	board.Parents = make([]sourcemetadata.Owner, len(req.GetParents()))
	for i, p := range req.GetParents() {
		o, err := parseOwner(p)
		if err != nil {
			return nil, err
		}
		board.Parents[i] = o
	}
	if req.GetOwner() != nil {
		o, err := parseOwner(req.GetOwner())
		if err != nil {
			return nil, err
		}
		board.Owner = &o
	}
	if req.GetSourceTypeId() != "" || req.GetSeedSourceId() != "" || req.GetDate() != nil || req.GetDateMark() != nil {
		typeID, err := optionalID(req.GetSourceTypeId())
		if err != nil {
			return nil, err
		}
		seedID, err := optionalID(req.GetSeedSourceId())
		if err != nil {
			return nil, err
		}
		board.NewSource = &sourcemetadata.NewSource{
			SourceTypeID: typeID,
			SeedSourceID: seedID,
			Date:         valuecodec.OptionalDateFromProto(req.GetDate()),
			DateMark:     parseValueMark(req.GetDateMark()),
		}
	}
	draft, err := parseDraft(req.GetMetadata())
	if err != nil {
		return nil, err
	}
	board.Draft = draft
	var out *engine.GetDraftMetadataBoardResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		got, err := sourcemetadata.ListDraftWorkspace(c, board)
		if err != nil {
			return err
		}
		out = &engine.GetDraftMetadataBoardResponse{
			Entries:         metadataEntriesProto(got.Entries),
			DateRequirement: requirementProto(got.Date),
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// ownerBoardProto is the owner's board in display order: ListWorkspace as wire
// entries. A missing owner is sourcemetadata.ErrInvalid.
func ownerBoardProto(c *database.Catalog, owner sourcemetadata.Owner) ([]*engine.MetadataWorkspaceEntry, error) {
	entries, err := sourcemetadata.ListWorkspace(c, owner)
	if err != nil {
		return nil, err
	}
	return metadataEntriesProto(entries), nil
}

// metadataEntriesProto is metadataEntryProto for a whole board, nil when empty.
func metadataEntriesProto(entries []sourcemetadata.WorkspaceEntry) []*engine.MetadataWorkspaceEntry {
	var out []*engine.MetadataWorkspaceEntry
	for _, e := range entries {
		out = append(out, metadataEntryProto(e))
	}
	return out
}

func metadataEntryProto(e sourcemetadata.WorkspaceEntry) *engine.MetadataWorkspaceEntry {
	out := &engine.MetadataWorkspaceEntry{
		Field:             metadataFieldProto(e.Field),
		Suggested:         e.Suggested,
		SortOrder:         int32(e.SortOrder),
		OpenHref:          e.OpenHref(),
		Requirement:       requirementProto(e.Annotation),
		Inherited:         inheritedProto(e),
		StaysWithoutValue: e.StaysWithoutValue,
		ListBelow:         e.ListBelow,
	}
	if e.Value != nil {
		out.HasValue = true
		out.ValueText = e.Value.ValueText
		out.Mark = valueMarkProto(e.Value.Mark)
		if e.Value.Mark != (valuemark.Mark{}) {
			out.DisplayText = citationformat.Display(sourcemetadata.CitationValue(*e.Value, e.Field))
		}
	}
	return out
}

// inheritedProto is the value an entry's owner inherits as a citation prints it,
// nil when nothing above the owner holds the field. A board copies it into every
// Artifact and graph of a Source, so the text is cut to citationformat.MaxDisplayBytes
// and a link longer than that is not sent: a link is never cut.
func inheritedProto(e sourcemetadata.WorkspaceEntry) *engine.InheritedMetadataValue {
	if e.Inherited == nil {
		return nil
	}
	href := e.InheritedOpenHref()
	if len(href) > citationformat.MaxDisplayBytes {
		href = ""
	}
	return &engine.InheritedMetadataValue{
		DisplayText: citationformat.Display(sourcemetadata.CitationValue(*e.Inherited, e.Field)),
		Mark:        valueMarkProto(e.Inherited.Mark),
		Owner:       &engine.MetadataOwner{Level: string(e.Inherited.Owner.Level), Id: database.UUIDString(e.Inherited.Owner.ID)},
		OpenHref:    href,
	}
}

// requirementProto is what the formats ask of a head as a wire requirement, nil
// when they do not read it.
func requirementProto(a sourcemetadata.Annotation) *engine.CitationRequirement {
	var need engine.CitationNeed
	switch a.Need {
	case citationformat.NeedNeeded:
		need = engine.CitationNeed_CITATION_NEED_NEEDED
	case citationformat.NeedUsed:
		need = engine.CitationNeed_CITATION_NEED_USED
	default:
		return nil
	}
	out := &engine.CitationRequirement{Need: need, MetElsewhere: a.MetElsewhere}
	for _, alt := range a.Alternatives {
		out.Alternatives = append(out.Alternatives, citationOptionProto(alt))
	}
	return out
}

// citationOptionProto is one option of a chain on the wire.
func citationOptionProto(alt sourcemetadata.Alternative) *engine.CitationRequirementOption {
	opt := &engine.CitationRequirementOption{Level: string(alt.Level), Builtin: alt.Builtin}
	if alt.Field != nil {
		opt.Field = metadataFieldProto(*alt.Field)
	}
	return opt
}
