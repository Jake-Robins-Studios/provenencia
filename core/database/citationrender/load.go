package citationrender

import (
	"database/sql"

	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// subject is what one Citation, or one Source alone, renders from: its path
// (the Citation then the owners above it, or the Source alone) and the values
// the path's rows answer. A Citation whose type row is missing has no format
// to render.
type subject struct {
	path   sourcemetadata.Path
	values sourcemetadata.CitationValues
}

// loadCitations reads the paths of the Citations with the given ids, in a fixed
// number of queries per 500 ids (sourcemetadata.ReadPathsTx). It returns one
// subject per Citation found, in input order, a repeated id once.
func loadCitations(tx *sql.Tx, ids [][]byte) ([]*subject, error) {
	owners := make([]sourcemetadata.Owner, 0, len(ids))
	for _, id := range database.UniqueBlobIDs(ids) {
		owners = append(owners, sourcemetadata.Owner{Level: vocabkey.LevelCitation, ID: id})
	}
	paths, err := sourcemetadata.ReadPathsTx(tx, owners)
	if err != nil {
		return nil, err
	}
	var subs []*subject
	for _, p := range paths {
		if p.Owners != nil {
			subs = append(subs, &subject{path: p})
		}
	}
	return subs, nil
}

// loadSource reads one Source's path as a subject with no Citation. A Source
// that is not in the catalog is sources.ErrNotFound.
func loadSource(tx *sql.Tx, id []byte) (*subject, error) {
	paths, err := sourcemetadata.ReadPathsTx(tx, []sourcemetadata.Owner{{Level: vocabkey.LevelSource, ID: id}})
	if err != nil {
		return nil, err
	}
	if paths[0].Owners == nil {
		return nil, sources.ErrNotFound
	}
	return &subject{path: paths[0]}, nil
}

// fillValues sets each subject's values: the stored values of the owners on its
// path, the field rows the templates name, and the built-ins its path answers
// (D-2). Only the fields the templates name by id are read.
func fillValues(tx *sql.Tx, subs []*subject, templates []*citationformat.Template) error {
	var fieldIDs [][]byte
	for _, t := range templates {
		for _, f := range t.Fields() {
			if f.ByID() {
				fieldIDs = append(fieldIDs, f.ID[:])
			}
		}
	}
	fields, err := metadatafields.MapByIDsTx(tx, fieldIDs)
	if err != nil {
		return err
	}

	var owners []sourcemetadata.Owner
	for _, s := range subs {
		owners = append(owners, s.path.Owners...)
	}
	rows, err := sourcemetadata.ListByOwnersTx(tx, owners)
	if err != nil {
		return err
	}
	byOwner := sourcemetadata.GroupByOwner(rows)

	for _, s := range subs {
		s.values = sourcemetadata.ValuesOf(byOwner, s.path, fields)
	}
	return nil
}
