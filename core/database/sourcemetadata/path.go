package sourcemetadata

import (
	"database/sql"
	"strconv"

	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/locator"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Path is one owner as a render or board reads it: the owner, then the owners
// above it nearest first (nil when the owner has no row), its Source type and
// Source, and the built-ins their rows answer.
type Path struct {
	Owners   []Owner
	TypeID   []byte
	SourceID []byte
	builtins map[citationformat.Target]citationformat.Value
}

// path is the owner, the owners above it, and what readBuiltinsTx filled.
func (a ownerAbove) path() Path {
	return Path{
		Owners:   append([]Owner{a.owner}, a.ancestors()...),
		TypeID:   a.typeID,
		SourceID: a.sourceID,
		builtins: a.builtins,
	}
}

// ReadPathsTx reads the Path of each owner, in order: its type read (catalogmodel
// decides which owners lie above it) and the built-ins its rows answer. An owner
// with no row is a zero Path; an unknown level or an id that is not 16 bytes is
// ErrInvalid.
func ReadPathsTx(tx *sql.Tx, owners []Owner) ([]Path, error) {
	for _, o := range owners {
		if _, err := storeFor(o); err != nil {
			return nil, err
		}
	}
	found, err := readAboveFound(tx, owners)
	if err != nil {
		return nil, err
	}
	read := make([]ownerAbove, 0, len(found))
	for _, a := range found {
		read = append(read, a)
	}
	if err := readBuiltinsTx(tx, read); err != nil {
		return nil, err
	}
	for _, a := range read {
		found[a.owner.key()] = a
	}
	out := make([]Path, len(owners))
	for i, o := range owners {
		if a, ok := found[o.key()]; ok {
			out[i] = a.path()
		}
	}
	return out, nil
}

// readBuiltinsTx sets each board's builtins from the rows of the owners on its
// path: a Source's title, its type's label and its date; an Artifact's label; a
// graph's name; a Citation's label and, when its locator names a file page, its
// image. Each level is read from its own table once for all boards. A row that
// does not read sets none of its level's built-ins; a board with no date whose
// Source row did not read is sources.ErrNotFound. A board with a date takes it
// as the Source's, and its type's label, in place of a Source row.
func readBuiltinsTx(tx *sql.Tx, boards []ownerAbove) error {
	ids := map[vocabkey.Level][][]byte{}
	var typeIDs [][]byte
	for _, b := range boards {
		for _, o := range append([]Owner{b.owner}, b.ancestors()...) {
			if o.ID != nil && o.Level != vocabkey.LevelSource {
				ids[o.Level] = append(ids[o.Level], o.ID)
			}
		}
		if b.date == nil && b.sourceID != nil {
			ids[vocabkey.LevelSource] = append(ids[vocabkey.LevelSource], b.sourceID)
		}
		if b.typeID != nil {
			typeIDs = append(typeIDs, b.typeID)
		}
	}
	cits, err := citations.GetManyTx(tx, ids[vocabkey.LevelCitation])
	if err != nil {
		return err
	}
	arts, err := artifacts.GetManyTx(tx, ids[vocabkey.LevelArtifact])
	if err != nil {
		return err
	}
	graphs, err := evidencegraphs.GetManyTx(tx, ids[vocabkey.LevelGraph])
	if err != nil {
		return err
	}
	srcs, err := sources.GetManyTx(tx, ids[vocabkey.LevelSource])
	if err != nil {
		return err
	}
	types, err := sourcetypes.GetManyTx(tx, typeIDs)
	if err != nil {
		return err
	}
	for i := range boards {
		b := &boards[i]
		b.builtins = map[citationformat.Target]citationformat.Value{}
		for _, o := range append([]Owner{b.owner}, b.ancestors()...) {
			if o.ID == nil {
				continue
			}
			switch o.Level {
			case vocabkey.LevelCitation:
				if c, ok := cits[string(o.ID)]; ok {
					b.builtins[citationformat.CitationLabel] = citationformat.Value{Text: c.Label}
					if page := locator.ArtifactPage(c.LocatorJSON); page > 0 {
						b.builtins[citationformat.CitationImage] = citationformat.Value{Text: strconv.Itoa(page)}
					}
				}
			case vocabkey.LevelArtifact:
				if a, ok := arts[string(o.ID)]; ok {
					b.builtins[citationformat.ArtifactLabel] = citationformat.Value{Text: a.Label}
				}
			case vocabkey.LevelGraph:
				if g, ok := graphs[string(o.ID)]; ok {
					b.builtins[citationformat.GraphName] = citationformat.Value{Text: g.Name}
				}
			}
		}
		typeLabel := citationformat.Value{Text: types[string(b.typeID)].Label}
		if b.date != nil {
			b.builtins[citationformat.SourceType] = typeLabel
			b.builtins[citationformat.SourceDate] = *b.date
			continue
		}
		src, ok := srcs[string(b.sourceID)]
		if !ok {
			return sources.ErrNotFound
		}
		b.builtins[citationformat.SourceTitle] = citationformat.Value{Text: src.Title}
		b.builtins[citationformat.SourceType] = typeLabel
		b.builtins[citationformat.SourceDate] = sources.CitationDate(src)
	}
	return nil
}
