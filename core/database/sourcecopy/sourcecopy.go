// Package sourcecopy creates a Source with its parts in one write: a new
// Source with a title and type and, each only when present, a description,
// Private, a published date (as a date row of its own, with its unknown or
// supplied mark), metadata with its layout, credibility and Artifacts, each
// Artifact with its own metadata. CreateFromDraft writes a Draft, for Add
// Source (built from a create request) and Copy Source. Copy reads the
// original into a Draft, keeps the parts the researcher chose, and writes it.
// It composes the owner packages inside the caller's writes.Run transaction and
// never calls writes.Run itself.
//
// A copy takes the sheet's head (title, type, description, Private, and the
// date with its mark), and the chosen metadata (the original's with the sheet's
// draft laid over it, through sourcemetadata.OverlayTx, the rule the sheet's
// board reads through) with its layout, credibility and any subset of the
// original's Artifacts, each chosen Artifact with its own
// metadata whatever the metadata choice says (the Artifact's metadata is part
// of the Artifact). Nothing of the original's head reaches the copy unless it
// is sent.
//
// Notes, Subjects, Citations, Observations, graphs and the cover are never
// copied.
package sourcecopy

import (
	"database/sql"
	"errors"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibility"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Draft is a new Source with its parts, read from an original (ReadDraft) or
// built from a create request. Every SourceID is nil until CreateFromDraft
// sets it to the new Source.
type Draft struct {
	Source      sources.CreateInput
	Date        *datevalue.Value // nil when the Source is undated; its ID is always nil
	DateMark    valuemark.Mark   // the date's unknown or supplied fact; it travels with the date
	Metadata    sourcemetadata.Draft
	Credibility *sourcecredibility.UpsertInput // nil when the Source has none
	Artifacts   []DraftArtifact                // the original's ref order
}

// DraftArtifact is one Artifact to create; FromID is the Artifact it was read from.
type DraftArtifact struct {
	FromID   []byte
	In       artifacts.CreateInput
	Metadata sourcemetadata.Draft // the Artifact's own, kept whatever CopyInput.Metadata says
}

// CopyInput is what the researcher chose on the Copy form: the head the sheet
// shows, as a Draft carries it, and which parts of the original to keep.
type CopyInput struct {
	SourceID []byte
	Source   sources.CreateInput
	Date     *datevalue.Value // nil: the copy is undated; its ID is always nil
	DateMark valuemark.Mark   // settled against Date by sources.SetDate
	Metadata bool
	// MetadataDraft, when set with Metadata, is the sheet's draft laid over the
	// original's metadata (sourcemetadata.OverlayTx). Set with Metadata false it
	// is sources.ErrInvalid.
	MetadataDraft *sourcemetadata.Draft
	Credibility   bool
	ArtifactIDs   [][]byte
}

// ReadDraft reads the parts a copy can take from a Source on tx (metadata,
// credibility, Artifacts); the head comes from the request. A missing Source is
// sources.ErrNotFound.
func ReadDraft(tx *sql.Tx, sourceID []byte) (Draft, error) {
	if _, err := sources.Lookup(tx, sourceID); err != nil {
		return Draft{}, err
	}
	var d Draft
	var err error

	if d.Metadata, err = sourcemetadata.ReadDraftTx(tx, sourcemetadata.Owner{Level: vocabkey.LevelSource, ID: sourceID}); err != nil {
		return Draft{}, err
	}

	cred, err := sourcecredibility.GetBySourceTx(tx, sourceID)
	switch {
	case err == nil:
		d.Credibility = &sourcecredibility.UpsertInput{
			CredibilityGradeID: cred.CredibilityGradeID,
			Argument:           cred.Argument,
		}
	case !errors.Is(err, sql.ErrNoRows):
		return Draft{}, err
	}

	arts, err := artifacts.ListBySourceTx(tx, sourceID)
	if err != nil {
		return Draft{}, err
	}
	owners := make([]sourcemetadata.Owner, len(arts))
	for i, a := range arts {
		owners[i] = sourcemetadata.Owner{Level: vocabkey.LevelArtifact, ID: a.ID}
	}
	held, err := sourcemetadata.ReadDraftsTx(tx, owners)
	if err != nil {
		return Draft{}, err
	}
	for i, a := range arts {
		d.Artifacts = append(d.Artifacts, DraftArtifact{
			FromID:   a.ID,
			In:       artifacts.CreateInput{FileID: a.FileID, Label: a.Label, Description: a.Description},
			Metadata: held[i],
		})
	}
	return d, nil
}

// CreateFromDraft writes the draft as a new Source and returns it with every
// change, in write order: Source, its date, metadata values, layout rows,
// credibility, then each Artifact followed by its metadata. The returned Source carries its date. The new
// Source keeps the default cover. The caller records the changes.
func CreateFromDraft(tx *database.Tx, userID []byte, d Draft) (sources.Source, []rowchange.Change, error) {
	src, changes, err := sources.Create(tx, userID, d.Source)
	if err != nil {
		return sources.Source{}, nil, err
	}

	src, more, err := sources.SetDate(tx, userID, src.ID, d.Date, d.DateMark)
	if err != nil {
		return sources.Source{}, nil, err
	}
	changes = append(changes, more...)

	more, err = sourcemetadata.CreateAll(tx, userID, sourcemetadata.Owner{Level: vocabkey.LevelSource, ID: src.ID}, d.Metadata)
	if err != nil {
		return sources.Source{}, nil, err
	}
	changes = append(changes, more...)

	if d.Credibility != nil {
		in := *d.Credibility
		in.SourceID = src.ID
		_, more, err := sourcecredibility.Upsert(tx, userID, in)
		if err != nil {
			return sources.Source{}, nil, err
		}
		changes = append(changes, more...)
	}

	for _, a := range d.Artifacts {
		in := a.In
		in.SourceID = src.ID
		art, more, err := artifacts.Create(tx, userID, in)
		if err != nil {
			return sources.Source{}, nil, err
		}
		changes = append(changes, more...)
		more, err = sourcemetadata.CreateAll(tx, userID, sourcemetadata.Owner{Level: vocabkey.LevelArtifact, ID: art.ID}, a.Metadata)
		if err != nil {
			return sources.Source{}, nil, err
		}
		changes = append(changes, more...)
	}
	return src, changes, nil
}

// Copy reads the original, keeps only the parts in, and creates the copy.
// The head always comes from in; sources.Create trims and validates it.
// A missing original, or an Artifact id that is not among the original's or is
// repeated, or a MetadataDraft with Metadata false, is sources.ErrInvalid before
// anything is written; a draft that sourcemetadata refuses is its ErrInvalid. The caller
// records the changes.
func Copy(tx *database.Tx, userID []byte, in CopyInput) (sources.Source, []rowchange.Change, error) {
	if tx == nil {
		return sources.Source{}, nil, sources.ErrInvalid
	}
	if err := database.RequireUserID(userID, sources.ErrInvalid); err != nil {
		return sources.Source{}, nil, err
	}
	d, err := ReadDraft(tx.Tx, in.SourceID)
	if err != nil {
		return sources.Source{}, nil, err
	}
	if d, err = apply(d, in); err != nil {
		return sources.Source{}, nil, err
	}
	if in.Metadata {
		if d.Metadata, err = sourcemetadata.OverlayTx(tx.Tx, d.Metadata, in.MetadataDraft); err != nil {
			return sources.Source{}, nil, err
		}
	}
	return CreateFromDraft(tx, userID, d)
}

// apply sets the head to what in sent and narrows the rest to what in chose.
func apply(d Draft, in CopyInput) (Draft, error) {
	d.Source = in.Source
	d.Date = in.Date
	d.DateMark = in.DateMark
	if !in.Metadata {
		if in.MetadataDraft != nil {
			return Draft{}, sources.ErrInvalid
		}
		d.Metadata = sourcemetadata.Draft{}
	}
	if !in.Credibility {
		d.Credibility = nil
	}

	chosen := make(map[string]struct{}, len(in.ArtifactIDs))
	for _, id := range in.ArtifactIDs {
		if _, dup := chosen[string(id)]; dup {
			return Draft{}, sources.ErrInvalid
		}
		chosen[string(id)] = struct{}{}
	}
	var kept []DraftArtifact
	for _, a := range d.Artifacts {
		if _, ok := chosen[string(a.FromID)]; ok {
			kept = append(kept, a)
			delete(chosen, string(a.FromID))
		}
	}
	if len(chosen) != 0 {
		return Draft{}, sources.ErrInvalid
	}
	d.Artifacts = kept
	return d, nil
}
