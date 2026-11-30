package handlers

import (
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecopy"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest/mediatypes"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"google.golang.org/protobuf/proto"
)

func ListSources(in []byte) ([]byte, error) {
	var req engine.ListSourcesRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("list_sources", err)
	}
	var out *engine.ListSourcesResponse
	err := withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		var rows []sources.Source
		var err error
		if ids := req.GetSourceIds(); len(ids) > 0 {
			var parsed [][]byte
			if parsed, err = parseIDs(ids); err != nil {
				return err
			}
			rows, err = sources.ListByIDs(c, parsed)
		} else {
			rows, err = sources.List(c)
		}
		if err != nil {
			return err
		}
		out = &engine.ListSourcesResponse{}
		covers, err := sourceCoverThumbnails(c, rows)
		if err != nil {
			return err
		}
		for _, s := range rows {
			sp := sourceProto(s)
			sp.ThumbnailRelPath = covers[string(s.ID)]
			sp.HasArtifact = s.HasArtifact
			out.Sources = append(out.Sources, sp)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func GetSourceWorkspace(in []byte) ([]byte, error) {
	var req engine.GetSourceWorkspaceRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("get_source_workspace", err)
	}
	sourceID, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	owner := sourcemetadata.Owner{Level: vocabkey.LevelSource, ID: sourceID}
	var out *engine.GetSourceWorkspaceResponse
	pass := &thumbnailPass{}
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		s, err := sources.Get(c, sourceID)
		if err != nil {
			return err
		}
		notes, err := sources.ListNotes(c, sourceID)
		if err != nil {
			return err
		}
		arts, artIDs, err := listArtifactsProto(c, sourceID, pass)
		if err != nil {
			return err
		}
		cred, err := credibilityForSource(c, sourceID)
		if err != nil {
			return err
		}

		graphs, err := evidencegraphs.List(c, sourceID)
		if err != nil {
			return err
		}
		// One read for the whole page: the Source, its Artifacts in page
		// order, then its graphs in list order.
		owners := make([]sourcemetadata.Owner, 0, 1+len(artIDs)+len(graphs))
		owners = append(owners, owner)
		for _, id := range artIDs {
			owners = append(owners, sourcemetadata.Owner{Level: vocabkey.LevelArtifact, ID: id})
		}
		for _, g := range graphs {
			owners = append(owners, sourcemetadata.Owner{Level: vocabkey.LevelGraph, ID: g.ID})
		}
		read, err := sourcemetadata.ListWorkspaces(c, owners)
		if err != nil {
			return err
		}
		boards := boardsProto(owners, read)

		sp, err := enrichSourceProto(c, s)
		if err != nil {
			return err
		}
		out = &engine.GetSourceWorkspaceResponse{Source: sp}
		for _, n := range notes {
			out.Notes = append(out.Notes, noteProto(n))
		}
		out.Artifacts = arts
		out.Metadata = boards[0].GetEntries()
		out.ArtifactMetadata = boards[1 : 1+len(artIDs)]
		out.GraphMetadata = boards[1+len(artIDs):]
		out.Credibility = cred
		out.DateRequirement = requirementProto(read[0].Date)
		return nil
	})
	if err == nil {
		err = pass.run(req.GetProjectDir(), nil)
	}
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// sourceHeadRequest is what CreateSourceRequest and CopySourceRequest share: the
// head of a new Source, read once by sourceHeadFromProto.
type sourceHeadRequest interface {
	GetSourceTypeId() string
	GetTitle() string
	GetDescription() string
	GetIsPrivate() bool
	GetDate() *engine.DateValueInput
	GetDateMark() *engine.ValueMark
}

// sourceHeadFromProto reads a request's type, title, description, Private, date
// and date mark. An absent or blank date is nil; the mark is settled against it
// by sources.SetDate.
func sourceHeadFromProto(r sourceHeadRequest) (sources.CreateInput, *datevalue.Value, valuemark.Mark, error) {
	typeID, err := parseID(r.GetSourceTypeId())
	if err != nil {
		return sources.CreateInput{}, nil, valuemark.Mark{}, err
	}
	return sources.CreateInput{
		SourceTypeID: typeID,
		Title:        r.GetTitle(),
		Description:  r.GetDescription(),
		Private:      r.GetIsPrivate(),
	}, valuecodec.OptionalDateFromProto(r.GetDate()), parseValueMark(r.GetDateMark()), nil
}

func CreateSource(in []byte) ([]byte, error) {
	var req engine.CreateSourceRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("create_source", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	head, date, mark, err := sourceHeadFromProto(&req)
	if err != nil {
		return nil, err
	}
	draft := sourcecopy.Draft{Source: head, Date: date, DateMark: mark}
	var out *engine.CreateSourceResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		s, res, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID},
			func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sourcecopy.CreateFromDraft(tx, userID, draft)
			})
		if err != nil {
			return err
		}
		sp, err := enrichSourceProto(c, s)
		if err != nil {
			return err
		}
		out = &engine.CreateSourceResponse{Source: sp, Effects: writeEffectsProto(res)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func CopySource(in []byte) ([]byte, error) {
	var req engine.CopySourceRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("copy_source", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	sourceID, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	head, date, mark, err := sourceHeadFromProto(&req)
	if err != nil {
		return nil, err
	}
	artifactIDs, err := parseIDs(req.GetArtifactIds())
	if err != nil {
		return nil, err
	}
	draft, err := parseDraft(req.GetMetadata())
	if err != nil {
		return nil, err
	}
	var out *engine.CopySourceResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		s, res, err := writes.Run(c, writes.Op{Action: "copy_source", UserID: userID},
			func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sourcecopy.Copy(tx, userID, sourcecopy.CopyInput{
					SourceID:      sourceID,
					Source:        head,
					Date:          date,
					DateMark:      mark,
					MetadataDraft: draft,
					Credibility:   req.GetCopyCredibility(),
					ArtifactIDs:   artifactIDs,
				})
			})
		if err != nil {
			return err
		}
		sp, err := enrichSourceProto(c, s)
		if err != nil {
			return err
		}
		out = &engine.CopySourceResponse{Source: sp, Effects: writeEffectsProto(res)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func UpdateSource(in []byte) ([]byte, error) {
	var req engine.UpdateSourceRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("update_source", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	id, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	typeID, err := parseID(req.GetSourceTypeId())
	if err != nil {
		return nil, err
	}
	var out *engine.UpdateSourceResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		prev, err := sources.Get(c, id)
		if err != nil {
			return err
		}
		s := sources.Source{
			ID:           id,
			Ref:          prev.Ref,
			SourceTypeID: typeID,
			Title:        req.GetTitle(),
			Description:  req.GetDescription(),
		}
		wrote, err := writes.RunChanges(c, writes.Op{Action: "update_source", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return sources.Update(tx, userID, s)
			})
		if err != nil {
			return err
		}
		got, err := sources.Get(c, id)
		if err != nil {
			return err
		}
		sp, err := enrichSourceProto(c, got)
		if err != nil {
			return err
		}
		out = &engine.UpdateSourceResponse{Source: sp, Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func DeleteSource(in []byte) ([]byte, error) {
	var req engine.DeleteSourceRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("delete_source", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	sourceID, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	var out *engine.DeleteSourceResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "delete_source", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return sources.Delete(tx, userID, sourceID)
			})
		if err != nil {
			return err
		}
		out = &engine.DeleteSourceResponse{Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func SetSourceCover(in []byte) ([]byte, error) {
	var req engine.SetSourceCoverRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("set_source_cover", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	sourceID, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	var primaryID []byte
	if req.GetPrimaryArtifactId() != "" {
		primaryID, err = parseID(req.GetPrimaryArtifactId())
		if err != nil {
			return nil, err
		}
	}
	var out *engine.SetSourceCoverResponse
	// Artifact mode needs the cover's thumbnail first. It is made outside the
	// session, so a first session reads the cover rule and plans it, and the
	// write below shares the session that commits it. NormalizeCover decides.
	set := func(c *database.Catalog) error {
		mode, artID, err := sources.NormalizeCover(c, sourceID, req.GetCoverMode(), primaryID)
		if err != nil {
			return err
		}
		got, wrote, err := writes.Run(c, writes.Op{Action: "set_source_cover", UserID: userID},
			func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sources.SetCover(tx, userID, sourceID, mode, artID)
			})
		if err != nil {
			return err
		}
		sp, err := enrichSourceProto(c, got)
		if err != nil {
			return err
		}
		out = &engine.SetSourceCoverResponse{Source: sp, Effects: writeEffectsProto(wrote)}
		return nil
	}
	if coverArtifactID, ok := sources.CoverArtifactID(req.GetCoverMode(), primaryID); ok {
		pass := &thumbnailPass{}
		err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
			fileID, err := sources.CoverArtifactFile(c, sourceID, coverArtifactID)
			if err != nil {
				return err
			}
			return pass.need(c, fileID, nil)
		})
		if err == nil {
			err = pass.run(req.GetProjectDir(), set)
		}
	} else {
		err = withProjectCatalog(req.GetProjectDir(), set)
	}
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// SetSourceDate gives the Source a date, edits its date in place, or clears it
// (no date, or a date with a blank kind).
func SetSourceDate(in []byte) ([]byte, error) {
	var req engine.SetSourceDateRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("set_source_date", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	sourceID, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	date := valuecodec.OptionalDateFromProto(req.GetDate())
	mark := parseValueMark(req.GetMark())
	var out *engine.SetSourceDateResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		got, wrote, err := writes.Run(c, writes.Op{Action: "set_source_date", UserID: userID},
			func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sources.SetDate(tx, userID, sourceID, date, mark)
			})
		if err != nil {
			return err
		}
		sp, err := enrichSourceProto(c, got)
		if err != nil {
			return err
		}
		out = &engine.SetSourceDateResponse{Source: sp, Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// SetSourcePublic marks a Source public or not public.
func SetSourcePublic(in []byte) ([]byte, error) {
	var req engine.SetSourcePublicRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("set_source_public", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	sourceID, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	var out *engine.SetSourcePublicResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		got, wrote, err := writes.Run(c, writes.Op{Action: "set_source_public", UserID: userID},
			func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sources.SetPublic(tx, userID, sourceID, req.GetIsPublic())
			})
		if err != nil {
			return err
		}
		sp, err := enrichSourceProto(c, got)
		if err != nil {
			return err
		}
		out = &engine.SetSourcePublicResponse{Source: sp, Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func AddSourceNote(in []byte) ([]byte, error) {
	var req engine.AddSourceNoteRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("add_source_note", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	sourceID, err := parseID(req.GetSourceId())
	if err != nil {
		return nil, err
	}
	var out *engine.AddSourceNoteResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		n, wrote, err := writes.Run(c, writes.Op{Action: "create_source_note", UserID: userID},
			func(tx *database.Tx) (sources.Note, []rowchange.Change, error) {
				return sources.AddNote(tx, userID, sourceID, req.GetBody())
			})
		if err != nil {
			return err
		}
		author, err := users.Lookup(c, userID)
		if err != nil {
			return err
		}
		n.AuthorDisplayName = author.DisplayName
		out = &engine.AddSourceNoteResponse{Note: noteProto(n), Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func UpdateSourceNote(in []byte) ([]byte, error) {
	var req engine.UpdateSourceNoteRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("update_source_note", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	noteID, err := parseID(req.GetNoteId())
	if err != nil {
		return nil, err
	}
	var out *engine.UpdateSourceNoteResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "update_source_note", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return sources.UpdateNote(tx, userID, noteID, req.GetBody())
			})
		if err != nil {
			return err
		}
		n, err := sources.GetNote(c, noteID)
		if err != nil {
			return err
		}
		out = &engine.UpdateSourceNoteResponse{Note: noteProto(n), Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func DeleteSourceNote(in []byte) ([]byte, error) {
	var req engine.DeleteSourceNoteRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("delete_source_note", err)
	}
	userID, err := parseUserID(req.GetUserId())
	if err != nil {
		return nil, err
	}
	noteID, err := parseID(req.GetNoteId())
	if err != nil {
		return nil, err
	}
	var out *engine.DeleteSourceNoteResponse
	err = withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		wrote, err := writes.RunChanges(c, writes.Op{Action: "delete_source_note", UserID: userID},
			func(tx *database.Tx) ([]rowchange.Change, error) {
				return sources.DeleteNote(tx, userID, noteID)
			})
		if err != nil {
			return err
		}
		out = &engine.DeleteSourceNoteResponse{Effects: writeEffectsProto(wrote)}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

func sourceProto(s sources.Source) *engine.Source {
	out := &engine.Source{
		Id:                database.UUIDString(s.ID),
		Ref:               s.Ref,
		SourceTypeId:      database.UUIDString(s.SourceTypeID),
		Title:             s.Title,
		Description:       s.Description,
		CoverMode:         s.CoverMode,
		PrimaryArtifactId: database.UUIDString(s.PrimaryArtifactID),
		UpdatedRevision:   s.Updated.Revision,
		UpdatedAt:         s.Updated.At,
		CreatedAt:         s.CreatedAt,
		IsPublic:          s.IsPublic,
		DateMark:          valueMarkProto(s.DateMark),
	}
	if s.Date != nil {
		out.Date = valuecodec.DateToProto(*s.Date)
	}
	if key, ok := sources.DateSortKey(s); ok {
		out.DateSortKey = &key
	}
	if s.DateMark != (valuemark.Mark{}) {
		out.DateDisplayText = citationformat.DisplayBuiltin(citationformat.SourceDate, sources.CitationDate(s))
	}
	return out
}

func noteProto(n sources.Note) *engine.SourceNote {
	return &engine.SourceNote{
		Id:                database.UUIDString(n.ID),
		SourceId:          database.UUIDString(n.SourceID),
		Body:              n.Body,
		AuthorDisplayName: n.AuthorDisplayName,
		CreatedAt:         n.CreatedAt,
	}
}

func fileRefProto(f files.File, relPath string) *engine.SourceFileRef {
	return &engine.SourceFileRef{
		Id:               database.UUIDString(f.ID),
		RelPath:          relPath,
		OriginalFilename: f.OriginalFilename,
		MediaType:        f.MediaType,
		ByteSize:         f.ByteSize,
		TypeIdentifiers:  mediatypes.TypeIdentifiers(f.MediaType),
	}
}
