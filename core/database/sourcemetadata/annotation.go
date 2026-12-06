package sourcemetadata

import (
	"bytes"
	"database/sql"

	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sqlbatch"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/google/uuid"
)

// Annotation is what the owner's Source type's citation formats ask of one
// head on a board: a metadata field, or the Source date.
// The zero Annotation is none: the formats do not read the head.
type Annotation struct {
	// Need is needed or used; "" is none.
	Need citationformat.Need
	// MetElsewhere is set only on a needed head: every needed chain it heads
	// already answers at the owner or above (the Source's value standing in
	// for an empty graph value), or at a later option of the chain. A
	// marked-unknown value answers.
	MetElsewhere bool
	// Alternatives are the later options of the needed chains the head
	// heads, in chain order, without repeats. Set only on a needed head.
	Alternatives []Alternative
}

// Alternative is one option of a chain: exactly one of Field (a metadata
// field, whose row loaded) and Builtin (the bare name, "date") is set, at Level.
type Alternative struct {
	Level   vocabkey.Level
	Field   *metadatafields.Field
	Builtin string
}

// Board is one owner's entries. A Source owner's board also carries what its
// type asks of the Source date; every other owner's is none.
type Board struct {
	Entries []WorkspaceEntry
	Date    Annotation
}

// CitationValue is what a stored metadata value gives a citation: its text and
// settled mark, and the unknown text its field prints. The boards' resolver and
// the renderer's both build a field's value from it.
func CitationValue(r Row, f metadatafields.Field) citationformat.Value {
	return citationformat.Value{Text: r.ValueText, Mark: r.Mark, UnknownText: f.UnknownText}
}

// PageFieldID is the id of the metadata field vocabkey.FieldPage names, or nil
// when the project has none or its key is ambiguous (a researcher's own field
// of the key never outranks the seed's: ResolveKeysTx prefers the Provenencia
// origin). It is the first step of reading a Citation's printed page; PageText
// is the second.
func PageFieldID(q database.Querier) ([]byte, error) {
	res, err := metadatafields.ResolveKeysTx(q, []string{vocabkey.FieldPage}, vocabkey.OriginProvenencia)
	if err != nil {
		return nil, err
	}
	return res.IDs[vocabkey.FieldPage], nil
}

// PageText is the printed page a Citation's own Page row gives a citation, the
// text and mark as the long form prints them ("14", "[14]", "unpaginated"), and
// "" when the row has no text to print. The graph's, the Artifact's and the
// Source's Page are never read.
func PageText(row Row, f metadatafields.Field) string {
	return citationformat.Display(CitationValue(row, f))
}

// CitationPages reads each Citation's own printed page in one batch: the text
// PageText gives for the Citation's own Page row, keyed by string(id). A
// Citation with no own Page row, or whose page prints nothing, is absent; a
// project with no page field has an empty map. No Citations return an empty map
// without a query.
func CitationPages(q database.Querier, citationIDs [][]byte) (map[string]string, error) {
	out := map[string]string{}
	if len(citationIDs) == 0 {
		return out, nil
	}
	fieldID, err := PageFieldID(q)
	if err != nil || fieldID == nil {
		return out, err
	}
	fields, err := metadatafields.MapByIDsTx(q, [][]byte{fieldID})
	if err != nil {
		return nil, err
	}
	field, ok := fields[string(fieldID)]
	if !ok {
		return out, nil
	}
	owners := make([]Owner, 0, len(citationIDs))
	for _, id := range citationIDs {
		owners = append(owners, Owner{Level: vocabkey.LevelCitation, ID: id})
	}
	rows, err := readByOwners(q, owners)
	if err != nil {
		return nil, err
	}
	for _, r := range rows {
		if text := ownPage(fieldID, r, field); text != "" {
			out[string(r.Owner.ID)] = text
		}
	}
	return out, nil
}

// ownPage is the printed page a Citation's own row gives: PageText when the
// row is of the page field pageID, "" for any other row or a row that prints
// nothing. It is the one selector CitationPages and ListCitationWorkspaces
// share.
func ownPage(pageID []byte, r Row, f metadatafields.Field) string {
	if pageID == nil || !bytes.Equal(r.FieldID, pageID) {
		return ""
	}
	return PageText(r, f)
}

// ListCitationWorkspaces is ListWorkspaces over Citations, with each one's own
// printed page: the text ownPage gives for the Citation's own Page row on its
// board, "" when it has none. The boards and the page field id are read in one
// transaction, so a page is always of the board it came with. No Citations
// return nil without opening a transaction.
func ListCitationWorkspaces(c *database.Catalog, citationIDs [][]byte) ([]Board, []string, error) {
	if len(citationIDs) == 0 {
		return nil, nil, nil
	}
	owners := make([]Owner, len(citationIDs))
	for i, id := range citationIDs {
		owners[i] = Owner{Level: vocabkey.LevelCitation, ID: id}
	}
	var boards []Board
	var pages []string
	err := c.Read(func(tx *sql.Tx) (err error) {
		boards, pages, err = listCitationWorkspacesTx(tx, owners)
		return err
	})
	if err != nil {
		return nil, nil, err
	}
	return boards, pages, nil
}

// listCitationWorkspacesTx is ListCitationWorkspaces on an open read
// transaction.
func listCitationWorkspacesTx(tx *sql.Tx, owners []Owner) ([]Board, []string, error) {
	byOwner, err := listWorkspaces(tx, owners)
	if err != nil {
		return nil, nil, err
	}
	pageID, err := PageFieldID(tx)
	if err != nil {
		return nil, nil, err
	}
	boards := make([]Board, len(owners))
	pages := make([]string, len(owners))
	for i, o := range owners {
		boards[i] = byOwner[o.key()]
		for _, e := range boards[i].Entries {
			if e.Value != nil {
				if text := ownPage(pageID, *e.Value, e.Field); text != "" {
					pages[i] = text
				}
			}
		}
	}
	return boards, pages, nil
}

// CitationValues answers a format's targets from what one render or board
// loaded: a field named by id from the rows of the nearest level that holds it
// (or, when the target names a level, from that level's rows alone), and a
// built-in from the Path it was built from. Any other target answers the zero Value: a field
// named by key (stored formats name fields by id), a built-in nothing set, a
// level with no rows. A board and a render both build it, so they cannot
// disagree about what answers. Nearest is the one place the levels are walked;
// Resolve and the boards' inherited values read it: nothing else reads Rows by
// level.
type CitationValues struct {
	// Rows holds the stored values per level, keyed by field id.
	Rows map[vocabkey.Level]map[string]Row
	// Fields holds the field rows that loaded; a value whose field row did not
	// load still answers, with no unknown text.
	Fields map[string]metadatafields.Field
	// builtins holds the value of each built-in the Path's rows answer.
	builtins map[citationformat.Target]citationformat.Value
}

// Resolve implements citationformat.Resolver.
func (v CitationValues) Resolve(t citationformat.Target) citationformat.Value {
	if t.Builtin != "" {
		return v.builtins[t]
	}
	if !t.Field.ByID() {
		return citationformat.Value{}
	}
	id := string(t.Field.ID[:])
	if t.Level != "" {
		if row, ok := v.Rows[t.Level][id]; ok {
			return CitationValue(row, v.Fields[id])
		}
		return citationformat.Value{}
	}
	if row, ok := v.Nearest(t.Field.ID); ok {
		return CitationValue(row, v.Fields[id])
	}
	return citationformat.Value{}
}

// Nearest is the row of the nearest level that holds field id, and false when
// no level does. The first row found answers, whatever its text: a value marked
// unknown at a nearer level stops the walk. Its Owner.Level says which level
// answered.
func (v CitationValues) Nearest(id uuid.UUID) (Row, bool) {
	for _, l := range vocabkey.NearestFirst() {
		if row, ok := v.Rows[l][string(id[:])]; ok {
			return row, true
		}
	}
	return Row{}, false
}

// Without is the values as if level l held nothing: a copy whose Rows lack l
// and whose built-ins lack every target at l. It shares Fields. A board asks it
// what the levels above the owner answer.
func (v CitationValues) Without(l vocabkey.Level) CitationValues {
	out := CitationValues{
		Rows:     make(map[vocabkey.Level]map[string]Row, len(v.Rows)),
		Fields:   v.Fields,
		builtins: make(map[citationformat.Target]citationformat.Value, len(v.builtins)),
	}
	for level, rows := range v.Rows {
		if level != l {
			out.Rows[level] = rows
		}
	}
	for t, val := range v.builtins {
		if t.Level != l {
			out.builtins[t] = val
		}
	}
	return out
}

// AppendOptions appends to dst the options of a chain's targets that can be
// shown, in order, each target once across calls sharing seen: a built-in, and
// a field named by id whose row is in fields. A field named by key, and one
// whose row did not load, is skipped.
func AppendOptions(dst []Alternative, seen map[citationformat.Target]bool, targets []citationformat.Target, fields map[string]metadatafields.Field) []Alternative {
	for _, t := range targets {
		if seen[t] {
			continue
		}
		seen[t] = true
		switch {
		case t.Builtin != "":
			dst = append(dst, Alternative{Level: t.Level, Builtin: t.Builtin})
		case t.Field.ByID():
			if f, ok := fields[string(t.Field.ID[:])]; ok {
				dst = append(dst, Alternative{Level: t.Level, Field: &f})
			}
		}
	}
	return dst
}

// rowsByField keys rows by field id.
func rowsByField(rows []Row) map[string]Row {
	out := make(map[string]Row, len(rows))
	for _, r := range rows {
		out[string(r.FieldID)] = r
	}
	return out
}

// levelNeeds is what a type's formats ask at one level: each field's need, the
// fields that head a chain in order of first appearance, and the chains each
// heads. A chain is flagged on its first option (its head): empty everywhere,
// that is where the researcher fills it. Its later options are only used.
type levelNeeds struct {
	need  map[uuid.UUID]citationformat.Need
	order []uuid.UUID
	heads map[uuid.UUID][]citationformat.Requirement
	// builtinHeads holds the chains headed by a built-in a board annotates,
	// keyed by that head: the Source date is its one key. It is filled only
	// for the source level.
	builtinHeads map[citationformat.Target][]citationformat.Requirement
	// listTargets holds the field targets the list form reads, by field id,
	// at any chain position. It is filled only below the Source: the list
	// entry reads the Source alone, so a value set below it is never printed
	// there (the board flags it; see WorkspaceEntry.ListBelow).
	listTargets map[uuid.UUID]citationformat.Target
}

// fieldAt is the id of t when it is a field, named by id, at level: one read
// nearest-first (no level) is at every level, one the list form reads at the
// Source alone.
func fieldAt(t citationformat.Target, level vocabkey.Level) (uuid.UUID, bool) {
	if t.Builtin != "" || (t.Level != "" && t.Level != level) || !t.Field.ByID() {
		return uuid.Nil, false
	}
	return t.Field.ID, true
}

// listFieldAt is the id of t when it is a field, named by id, that the list
// form reads (its Level is citationformat.ListFormLevel). fieldAt keeps such a
// target off every board but the Source's; listFieldAt is how a lower board
// still sees it.
func listFieldAt(t citationformat.Target) (uuid.UUID, bool) {
	if t.Builtin != "" || t.Level != citationformat.ListFormLevel || !t.Field.ByID() {
		return uuid.Nil, false
	}
	return t.Field.ID, true
}

// needsAt reads the chains of one type at one level. The first option of a chain
// is its head and takes the chain's need; every later option that is a field at
// level is used. A field's need is the strongest over its chains. At the source
// level it also keeps the chains headed by the Source date. Below the Source it
// also keeps every list-form field target, whatever its chain position.
func needsAt(chains []citationformat.Requirement, level vocabkey.Level) levelNeeds {
	ln := levelNeeds{
		need:  map[uuid.UUID]citationformat.Need{},
		heads: map[uuid.UUID][]citationformat.Requirement{},
	}
	if level == vocabkey.LevelSource {
		ln.builtinHeads = map[citationformat.Target][]citationformat.Requirement{}
	}
	if level != citationformat.ListFormLevel {
		ln.listTargets = map[uuid.UUID]citationformat.Target{}
	}
	for _, ch := range chains {
		for i, t := range ch.Targets {
			if id, ok := listFieldAt(t); ok && ln.listTargets != nil {
				ln.listTargets[id] = t
			}
			id, isField := fieldAt(t, level)
			switch {
			case i > 0 && isField:
				ln.need[id] = ln.need[id].Max(citationformat.NeedUsed)
			case i > 0:
			case isField:
				if _, seen := ln.heads[id]; !seen {
					ln.order = append(ln.order, id)
				}
				ln.heads[id] = append(ln.heads[id], ch)
				ln.need[id] = ln.need[id].Max(ch.Need)
			case ln.builtinHeads != nil && t == citationformat.SourceDate:
				ln.builtinHeads[t] = append(ln.builtinHeads[t], ch)
			}
		}
	}
	return ln
}

// fieldIDs is every field id annotating this level can name: the heads and the
// field options after them, at any level.
func (ln levelNeeds) fieldIDs() [][]byte {
	var out [][]byte
	for _, id := range ln.order {
		out = append(out, id[:])
	}
	each := func(chains []citationformat.Requirement) {
		for _, ch := range chains {
			for _, t := range ch.Targets[1:] {
				if t.Builtin == "" && t.Field.ByID() {
					out = append(out, t.Field.ID[:])
				}
			}
		}
	}
	for _, chains := range ln.heads {
		each(chains)
	}
	for _, chains := range ln.builtinHeads {
		each(chains)
	}
	return out
}

// annotate is what the formats ask of one head. A field head (a target with no
// level) reads its need from the board's level; a built-in head from the chains
// it heads. A needed head is met elsewhere when every needed chain it heads is
// met: its own first option answers in above (the owner's levels left out), or
// it has a later option that answers in r (citationformat.Met on the chain's
// tail). The head's own value at the owner is not elsewhere. The alternatives
// are the tails' options, a field only when its row loaded.
func annotate(ln levelNeeds, head citationformat.Target, r, above citationformat.Resolver, fields map[string]metadatafields.Field) Annotation {
	var need citationformat.Need
	var chains []citationformat.Requirement
	if head.Builtin != "" {
		chains = ln.builtinHeads[head]
		for _, ch := range chains {
			need = need.Max(ch.Need)
		}
	} else {
		need = ln.need[head.Field.ID]
		chains = ln.heads[head.Field.ID]
	}
	a := Annotation{Need: need}
	if need != citationformat.NeedNeeded {
		return a
	}
	a.MetElsewhere = true
	seen := map[citationformat.Target]bool{}
	for _, ch := range chains {
		if ch.Need != citationformat.NeedNeeded {
			continue
		}
		tail := ch.Targets[1:]
		if !citationformat.Met(ch.Targets[:1], above) && (len(tail) == 0 || !citationformat.Met(tail, r)) {
			a.MetElsewhere = false
		}
		a.Alternatives = AppendOptions(a.Alternatives, seen, tail, fields)
	}
	return a
}

// ownerAbove is one owner and what its type read names above it: its Source's
// type id and id, and the ids its up columns name, by level. A draft board's
// owner holds draft instead of what the catalog stores for it: a new owner has
// no id, and the ids above it are those its row would name.
type ownerAbove struct {
	owner    Owner
	typeID   []byte
	sourceID []byte
	upIDs    map[vocabkey.Level][]byte
	// draft, when set, is the owner's own values and layout (settled, in the
	// order overlay gives); buildBoards reads none of them from the catalog.
	draft *Draft
	// date, when set, is the Source date in place of the Source row's: the
	// board's Source has no row yet.
	date *citationformat.Value
	// builtins are the built-ins the rows on the owner's path answer, set by
	// readBuiltinsTx.
	builtins map[citationformat.Target]citationformat.Value
}

// ancestors are the owners above this one, nearest first (ownersAbove).
func (a ownerAbove) ancestors() []Owner {
	return ownersAbove(a.owner.Level, a.upIDs, a.sourceID)
}

// owners is the owner, then the owners above it, nearest first.
func (a ownerAbove) owners() []Owner {
	return append([]Owner{a.owner}, a.ancestors()...)
}

// typesIn reads each owner's Source type, Source and up ids at one level,
// calling fn per owner. ids are bounded by the caller as sqlbatch.Query
// batches them.
func typesIn(tx *sql.Tx, st *store, ids [][]byte, fn func(ownerAbove)) error {
	return sqlbatch.Query(tx, st.typeIn, st.typeSuffix, nil, ids, func(rows *sql.Rows) error {
		a := ownerAbove{owner: Owner{Level: st.level}}
		upIDs := make([][]byte, len(st.ups))
		dest := []any{&a.owner.ID, &a.typeID, &a.sourceID}
		for i := range upIDs {
			dest = append(dest, &upIDs[i])
		}
		if err := rows.Scan(dest...); err != nil {
			return err
		}
		if len(st.ups) > 0 {
			a.upIDs = make(map[vocabkey.Level][]byte, len(st.ups))
			for i, up := range st.ups {
				a.upIDs[up] = upIDs[i]
			}
		}
		fn(a)
		return nil
	})
}

// ValuesOf is the resolver over the stored rows of the owners on a Path, one
// level each, the field rows that loaded, and the built-ins the Path's rows
// answer. A board and a render both build their values here, so a built-in
// reaches both at once.
func ValuesOf(rows OwnerRows, p Path, fields map[string]metadatafields.Field) CitationValues {
	v := CitationValues{
		Rows:     make(map[vocabkey.Level]map[string]Row, len(p.Owners)),
		Fields:   fields,
		builtins: make(map[citationformat.Target]citationformat.Value, len(p.builtins)),
	}
	for _, o := range p.Owners {
		v.Rows[o.Level] = rows.Of(o)
	}
	for t, val := range p.builtins {
		v.builtins[t] = val
	}
	return v
}

// needOfTx is how much the owner's type's formats need the field on a board at
// the owner's level. An owner that does not exist is ErrInvalid.
func needOfTx(tx *sql.Tx, owner Owner, fieldID []byte) (citationformat.Need, error) {
	above, err := readAbove(tx, []Owner{owner})
	if err != nil {
		return "", err
	}
	typeID := above[owner.key()].typeID
	reqs, err := sourcetypes.RequirementsTx(tx, [][]byte{typeID})
	if err != nil {
		return "", err
	}
	id, err := uuid.FromBytes(fieldID)
	if err != nil {
		return "", ErrInvalid
	}
	return needsAt(reqs[string(typeID)], owner.Level).need[id], nil
}
