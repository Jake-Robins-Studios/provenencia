// Package sourcemetadata stores descriptive metadata values for an owner (a
// Source, an Artifact, an Evidence graph or a Citation, which share the same
// functions), plus the per-owner layout (dismissed suggestions and field
// order) that the metadata editor reads back through ListWorkspace. Every function
// takes an Owner, a vocabkey.Level and an id; a level with no store entry is
// ErrInvalid. Set, Clear, DismissSuggestion, Reorder, CreateAll, and Apply run
// inside writes.Run and return the row changes that Run records.
package sourcemetadata

import (
	"bytes"
	"database/sql"
	"errors"
	"slices"
	"sort"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcevocab"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sqlbatch"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/urlshape"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/google/uuid"
)

// ErrInvalid is a refused metadata request. A refused value carries its field's
// wire id as params[0], for the client to place the message on its row; it is
// never shown.
var ErrInvalid = apperr.New(apperr.CodeSourceMetadataInvalid, apperr.KindUser)

// Row is one stored metadata value.
type Row struct {
	ID        []byte
	Owner     Owner
	FieldID   []byte
	ValueText string
	// Mark says whether the value is unknown (ValueText is "") or supplied.
	Mark valuemark.Mark
}

// Input is one value of a Set or a Draft.
type Input struct {
	FieldID   []byte
	ValueText string
	Mark      valuemark.Mark
}

// Draft is what an owner's metadata form or copy holds: one value per field,
// and layout rows written as given.
type Draft struct {
	Values []Input     // one per field
	Layout []LayoutRow // written verbatim
}

// WorkspaceEntry is a suggested, headed or extra field for the owner's edit UI:
// a field the type suggests, one its citation formats head, or a stored value.
type WorkspaceEntry struct {
	Field metadatafields.Field
	Value *Row // nil when suggested or headed but unset
	// Suggested is true when the type suggests the field; a
	// field only its formats head is not suggested.
	Suggested bool
	// Annotation is what the type's citation formats ask of the field.
	Annotation Annotation
	// SortOrder is the position ListWorkspace returned the entry in: the
	// layout order once the owner has any layout row, otherwise the type's
	// suggestion order (0 for extras).
	SortOrder int
	// Inherited is the row of the nearest level above the owner that holds the
	// field (CitationValues.Nearest), whether or not the entry has a value of
	// its own; nil when nothing above holds it.
	Inherited *Row
	// StaysWithoutValue is true when the board keeps the entry with no value of
	// its own: the type suggests the field, or its formats head it.
	StaysWithoutValue bool
	// ListBelow is true when the entry has a value of its own (any mark), the
	// source list citation format reads the field, and the Source gives it no
	// answer: the list entry reads the Source alone, so this value never
	// prints there. It is false on a Source board.
	ListBelow bool
}

// OpenHref is the web link to open for this entry's own value: the
// browser-ready form of a url-typed value (urlshape.Href), or "" when the
// entry has no value, is not a url field, or holds a value that is not a web
// address (a damaged row).
func (e WorkspaceEntry) OpenHref() string {
	return openHref(e.Field, e.Value)
}

// InheritedOpenHref is OpenHref for the inherited value.
func (e WorkspaceEntry) InheritedOpenHref() string {
	return openHref(e.Field, e.Inherited)
}

func openHref(f metadatafields.Field, r *Row) string {
	if r == nil || f.DataType != metadatafields.DataTypeURL {
		return ""
	}
	return urlshape.Href(r.ValueText)
}

// LayoutRow is one layout row for a field.
type LayoutRow struct {
	FieldID   []byte
	SortOrder int
	Dismissed bool
}

// Set upserts a metadata value for (owner, field). The caller records the
// returned changes. An unchanged value returns the existing row and no changes.
// The mark is settled against the text (normalizeFor); a refused value is
// ErrInvalid naming its field.
func Set(tx *database.Tx, userID []byte, owner Owner, in Input) (Row, []rowchange.Change, error) {
	st, err := storeFor(owner)
	if err != nil {
		return Row{}, nil, err
	}
	if tx == nil || len(in.FieldID) != 16 {
		return Row{}, nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return Row{}, nil, err
	}

	if err := requireOwner(tx.Tx, st, owner); err != nil {
		return Row{}, nil, err
	}
	fields, err := loadFields(tx.Tx, [][]byte{in.FieldID})
	if err != nil {
		return Row{}, nil, err
	}
	field := fields[string(in.FieldID)]

	normalized, err := normalizeFor(field, in.ValueText, in.Mark)
	if err != nil {
		return Row{}, nil, err
	}

	prev, err := getPairTx(tx.Tx, st, owner, in.FieldID)
	creating := errors.Is(err, sql.ErrNoRows)
	if err != nil && !creating {
		return Row{}, nil, err
	}
	var prevRow *Row
	if !creating {
		prevRow = &prev
	}

	row, change, err := putValueTx(tx.Tx, st, owner, prevRow, normalized)
	if err != nil {
		return Row{}, nil, err
	}
	if change == nil {
		return row, nil, nil
	}
	changes := []rowchange.Change{*change}
	if creating {
		// A field the researcher just filled needs a place in the owner's
		// order; appending keeps an existing hand-sorted layout intact.
		layout, err := appendLayoutTx(tx.Tx, st, owner, in.FieldID)
		if err != nil {
			return Row{}, nil, err
		}
		if layout != nil {
			changes = append(changes, *layout)
		}
	}
	return row, changes, nil
}

// putValueTx writes the already normalized and settled value (normalizeFor) as
// the owner's value for its field: an insert when prev is nil, nothing (prev
// and a nil change) when the text and mark equal the stored pair, an update
// otherwise. It writes no layout row; Set appends one and CreateAll writes the
// caller's.
func putValueTx(tx *sql.Tx, st *store, owner Owner, prev *Row, in Input) (Row, *rowchange.Change, error) {
	if prev == nil {
		row, change, err := insertValueTx(tx, st, owner, in.FieldID, in.ValueText, in.Mark)
		if err != nil {
			return Row{}, nil, err
		}
		return row, &change, nil
	}
	if prev.ValueText == in.ValueText && prev.Mark == in.Mark {
		return *prev, nil, nil
	}
	return updateValueTx(tx, st, *prev, in.ValueText, in.Mark)
}

// auditFields is a value row as change columns: every column, so a create, a
// delete here and a facet release of the row (deleteimpact) read alike. An
// unknown row's value_text is nil.
func auditFields(st *store, r Row) map[string]any {
	return map[string]any{
		"id":           database.UUIDString(r.ID),
		st.ownerColumn: database.UUIDString(r.Owner.ID),
		"field_id":     database.UUIDString(r.FieldID),
		"value_text":   database.NullString(r.ValueText),
		"is_unknown":   r.Mark.Unknown,
		"is_supplied":  r.Mark.Supplied,
	}
}

// insertValueTx inserts the already normalized text and mark as the owner's
// value for the field and returns the row with its create change.
func insertValueTx(tx *sql.Tx, st *store, owner Owner, fieldID []byte, normalized string, mark valuemark.Mark) (Row, rowchange.Change, error) {
	id, err := uuid.NewV7()
	if err != nil {
		return Row{}, rowchange.Change{}, err
	}
	idBytes := id[:]
	if _, err := tx.Exec(st.insert, idBytes, owner.ID, fieldID, database.NullString(normalized), boolInt(mark.Unknown), boolInt(mark.Supplied)); err != nil {
		return Row{}, rowchange.Change{}, mapConstraint(err)
	}
	row := Row{
		ID:        append([]byte(nil), idBytes...),
		Owner:     Owner{Level: owner.Level, ID: append([]byte(nil), owner.ID...)},
		FieldID:   append([]byte(nil), fieldID...),
		ValueText: normalized,
		Mark:      mark,
	}
	return row, rowchange.Created(st.values, row.ID, auditFields(st, row)), nil
}

// updateValueTx writes the new, already normalized text and mark over prev's
// row. Its change carries only the columns that differ.
func updateValueTx(tx *sql.Tx, st *store, prev Row, normalized string, mark valuemark.Mark) (Row, *rowchange.Change, error) {
	if _, err := tx.Exec(st.update, database.NullString(normalized), boolInt(mark.Unknown), boolInt(mark.Supplied), prev.ID); err != nil {
		return Row{}, nil, mapConstraint(err)
	}
	row := Row{
		ID:        append([]byte(nil), prev.ID...),
		Owner:     Owner{Level: prev.Owner.Level, ID: append([]byte(nil), prev.Owner.ID...)},
		FieldID:   append([]byte(nil), prev.FieldID...),
		ValueText: normalized,
		Mark:      mark,
	}
	return row, rowchange.Updated(st.values, row.ID, auditFields(st, prev), auditFields(st, row)), nil
}

// deleteValueTx deletes prev's row and returns its delete change.
func deleteValueTx(tx *sql.Tx, st *store, prev Row) (rowchange.Change, error) {
	if _, err := tx.Exec(st.delete, prev.Owner.ID, prev.FieldID); err != nil {
		return rowchange.Change{}, err
	}
	return rowchange.Deleted(st.values, prev.ID, auditFields(st, prev)), nil
}

// layoutChange builds every layout row change: the owner column and field_id
// are always written ({nil, id} on a create, {id, id} on an update, the shape
// effects scopes by), with diffs beside them. EntityID is the field id.
func layoutChange(st *store, owner Owner, fieldID []byte, action string, diffs map[string]rowchange.FieldDiff) rowchange.Change {
	ownerID, field := database.UUIDString(owner.ID), database.UUIDString(fieldID)
	fields := make(map[string]rowchange.FieldDiff, len(diffs)+2)
	if action == rowchange.ActionCreate {
		fields[st.ownerColumn] = rowchange.FieldDiff{Old: nil, New: ownerID}
		fields["field_id"] = rowchange.FieldDiff{Old: nil, New: field}
	} else {
		fields[st.ownerColumn] = rowchange.FieldDiff{Old: ownerID, New: ownerID}
		fields["field_id"] = rowchange.FieldDiff{Old: field, New: field}
	}
	for k, v := range diffs {
		fields[k] = v
	}
	return rowchange.Change{
		EntityType: st.layout,
		EntityID:   append([]byte(nil), fieldID...),
		Action:     action,
		Fields:     fields,
	}
}

// insertLayoutTx writes a layout row as given and returns its create change.
func insertLayoutTx(tx *sql.Tx, st *store, owner Owner, l LayoutRow) (rowchange.Change, error) {
	if _, err := tx.Exec(st.layoutInsert, owner.ID, l.FieldID, l.SortOrder, boolInt(l.Dismissed)); err != nil {
		return rowchange.Change{}, mapConstraint(err)
	}
	return layoutCreated(st, owner, l), nil
}

// layoutCreated is the create change for a stored layout row.
func layoutCreated(st *store, owner Owner, l LayoutRow) rowchange.Change {
	return layoutChange(st, owner, l.FieldID, rowchange.ActionCreate, map[string]rowchange.FieldDiff{
		"sort_order": {Old: nil, New: l.SortOrder},
		"dismissed":  {Old: nil, New: l.Dismissed},
	})
}

// appendLayoutTx gives the field a place at the end of the owner's order and
// returns its create change; a field that already has a layout row (dismissed,
// or placed by a reorder) keeps it and returns nil.
func appendLayoutTx(tx *sql.Tx, st *store, owner Owner, fieldID []byte) (*rowchange.Change, error) {
	res, err := tx.Exec(st.layoutAppend, owner.ID, fieldID, owner.ID)
	if err != nil {
		return nil, mapConstraint(err)
	}
	if n, err := res.RowsAffected(); err != nil {
		return nil, err
	} else if n == 0 {
		return nil, nil
	}
	ch, err := readLayoutCreated(tx, st, owner, fieldID)
	if err != nil {
		return nil, err
	}
	return &ch, nil
}

// readLayoutCreated reads back the layout row a write just created and returns
// its create change, so the create records every column whatever its SQL set.
func readLayoutCreated(tx *sql.Tx, st *store, owner Owner, fieldID []byte) (rowchange.Change, error) {
	l, err := getLayoutTx(tx, st, owner, fieldID)
	if err != nil {
		return rowchange.Change{}, err
	}
	return layoutCreated(st, owner, l), nil
}

// updateLayoutTx writes next over prev's layout row and returns its update
// change, which carries only the columns that differ.
func updateLayoutTx(tx *sql.Tx, st *store, owner Owner, prev, next LayoutRow) (rowchange.Change, error) {
	if _, err := tx.Exec(st.layoutUpdate, next.SortOrder, boolInt(next.Dismissed), owner.ID, next.FieldID); err != nil {
		return rowchange.Change{}, mapConstraint(err)
	}
	diffs := map[string]rowchange.FieldDiff{}
	if prev.SortOrder != next.SortOrder {
		diffs["sort_order"] = rowchange.FieldDiff{Old: prev.SortOrder, New: next.SortOrder}
	}
	if prev.Dismissed != next.Dismissed {
		diffs["dismissed"] = rowchange.FieldDiff{Old: prev.Dismissed, New: next.Dismissed}
	}
	return layoutChange(st, owner, next.FieldID, rowchange.ActionUpdate, diffs), nil
}

// CreateAll writes values and layout rows verbatim onto an owner that has
// neither, so a copy reads back in the original's order with the original's
// dismissed flags. Unlike Set it appends no layout row of its own. It is Apply
// on an empty owner: changes are the value changes in input order, then the
// layout changes in input order. The caller records them.
func CreateAll(tx *database.Tx, userID []byte, owner Owner, d Draft) ([]rowchange.Change, error) {
	st, err := storeFor(owner)
	if err != nil {
		return nil, err
	}
	if tx == nil {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}
	if len(d.Values) == 0 && len(d.Layout) == 0 {
		return nil, nil
	}
	have, err := readOwnerTx(tx.Tx, st, owner)
	if err != nil {
		return nil, err
	}
	if len(have.values) > 0 || len(have.layout) > 0 {
		return nil, ErrInvalid
	}
	return apply(tx, userID, st, owner, have, d)
}

// Apply saves a draft: it makes the owner's stored values equal d.Values and
// makes each layout row d.Layout lists equal that row, as given. A value the
// draft leaves out is deleted (an empty draft clears every value); a layout row
// the draft leaves out stays, so a draft never undoes a dismiss by omission.
// Apply appends no layout row for a new value: a caller with a board sends the
// whole order as d.Layout. Only differing rows are written. The caller records
// the returned changes. A refused value is ErrInvalid naming its field (the
// first in draft order); any other refusal is a bare ErrInvalid.
func Apply(tx *database.Tx, userID []byte, owner Owner, d Draft) ([]rowchange.Change, error) {
	st, err := storeFor(owner)
	if err != nil {
		return nil, err
	}
	if tx == nil {
		return nil, ErrInvalid
	}
	have, err := readOwnerTx(tx.Tx, st, owner)
	if err != nil {
		return nil, err
	}
	return apply(tx, userID, st, owner, have, d)
}

// checkFieldIDs is ErrInvalid unless every id is 16 bytes and listed once. It
// returns the set of ids.
func checkFieldIDs(ids [][]byte) (map[string]struct{}, error) {
	seen := make(map[string]struct{}, len(ids))
	for _, id := range ids {
		if len(id) != 16 {
			return nil, ErrInvalid
		}
		if _, dup := seen[string(id)]; dup {
			return nil, ErrInvalid
		}
		seen[string(id)] = struct{}{}
	}
	return seen, nil
}

// normalizeDraftTx is the one check of a draft, for the write (apply) and the
// read (ListDraftWorkspace) alike: every value id and every layout id is 16
// bytes and listed once, every field the draft names exists, and each value is
// normalized for its field's type and its mark settled (normalizeFor). It
// returns the draft with each value's text normalized and mark settled; the
// layout is as given. A refused value is ErrInvalid naming its field (the first
// in draft order); any other refusal is a bare ErrInvalid.
func normalizeDraftTx(tx *sql.Tx, d Draft) (Draft, error) {
	valueIDs := make([][]byte, len(d.Values))
	for i, in := range d.Values {
		valueIDs[i] = in.FieldID
	}
	if _, err := checkFieldIDs(valueIDs); err != nil {
		return Draft{}, err
	}
	layoutIDs := make([][]byte, len(d.Layout))
	for i, l := range d.Layout {
		layoutIDs[i] = l.FieldID
	}
	if _, err := checkFieldIDs(layoutIDs); err != nil {
		return Draft{}, err
	}
	ids := append(valueIDs, layoutIDs...)
	var fields map[string]metadatafields.Field
	if len(ids) > 0 {
		var err error
		if fields, err = loadFields(tx, ids); err != nil {
			return Draft{}, err
		}
	}
	out := Draft{Layout: d.Layout}
	if len(d.Values) > 0 {
		out.Values = make([]Input, len(d.Values))
	}
	for i, in := range d.Values {
		n, err := normalizeFor(fields[string(in.FieldID)], in.ValueText, in.Mark)
		if err != nil {
			return Draft{}, err
		}
		out.Values[i] = n
	}
	return out, nil
}

// overlay is OverlayTx's pure step: a draft laid over what an owner holds, the rule for what a
// draft leaves: the values are over.Values (an empty list clears every value),
// and the layout is over.Layout in over's order, then the rows of base.Layout
// that over does not list, in base order, so a draft never undoes a dismiss by
// omission. A nil over is base as is. It is pure: no catalog, no normalization,
// no check; normalizeDraftTx checks a draft first (OverlayTx does).
func overlay(base Draft, over *Draft) Draft {
	if over == nil {
		return base
	}
	listed := make(map[string]struct{}, len(over.Layout))
	layout := make([]LayoutRow, 0, len(over.Layout)+len(base.Layout))
	for _, l := range over.Layout {
		listed[string(l.FieldID)] = struct{}{}
		layout = append(layout, l)
	}
	for _, l := range base.Layout {
		if _, ok := listed[string(l.FieldID)]; !ok {
			layout = append(layout, l)
		}
	}
	if len(layout) == 0 {
		layout = nil
	}
	return Draft{Values: slices.Clone(over.Values), Layout: layout}
}

// OverlayTx is the one "lay a draft over a base": over checked and normalized
// as Apply would (normalizeDraftTx), then laid over base (overlay). A nil over
// is base. Apply writes through it, the draft board reads through it, and Copy
// Source lays the sheet's draft over the original's metadata through it, so the
// read, the save and the copy compose alike.
func OverlayTx(tx *sql.Tx, base Draft, over *Draft) (Draft, error) {
	if over == nil {
		return base, nil
	}
	normalized, err := normalizeDraftTx(tx, *over)
	if err != nil {
		return Draft{}, err
	}
	return overlay(base, &normalized), nil
}

// apply checks the whole draft before it writes anything (normalizeDraftTx),
// then writes the difference between what the owner holds and overlay of the
// draft over it: the value changes (deletes in field-id order, then inserts and
// updates in draft order) and the layout changes (inserts and updates in draft
// order).
func apply(tx *database.Tx, userID []byte, st *store, owner Owner, have stored, d Draft) ([]rowchange.Change, error) {
	if tx == nil {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}
	if err := requireOwner(tx.Tx, st, owner); err != nil {
		return nil, err
	}
	target, err := OverlayTx(tx.Tx, Draft{Values: inputsOf(have.values), Layout: have.layout}, &d)
	if err != nil {
		return nil, err
	}

	haveValue := make(map[string]Row, len(have.values))
	for _, r := range have.values {
		haveValue[string(r.FieldID)] = r
	}
	haveLayout := make(map[string]LayoutRow, len(have.layout))
	for _, l := range have.layout {
		haveLayout[string(l.FieldID)] = l
	}
	kept := make(map[string]struct{}, len(target.Values))
	for _, in := range target.Values {
		kept[string(in.FieldID)] = struct{}{}
	}

	var changes []rowchange.Change
	for _, prev := range have.values {
		if _, ok := kept[string(prev.FieldID)]; ok {
			continue
		}
		change, err := deleteValueTx(tx.Tx, st, prev)
		if err != nil {
			return nil, err
		}
		changes = append(changes, change)
	}
	for _, in := range target.Values {
		var prevRow *Row
		if prev, ok := haveValue[string(in.FieldID)]; ok {
			prevRow = &prev
		}
		_, change, err := putValueTx(tx.Tx, st, owner, prevRow, in)
		if err != nil {
			return nil, err
		}
		if change != nil {
			changes = append(changes, *change)
		}
	}
	for _, l := range target.Layout {
		prev, ok := haveLayout[string(l.FieldID)]
		switch {
		case !ok:
			change, err := insertLayoutTx(tx.Tx, st, owner, l)
			if err != nil {
				return nil, err
			}
			changes = append(changes, change)
		case prev.SortOrder != l.SortOrder || prev.Dismissed != l.Dismissed:
			change, err := updateLayoutTx(tx.Tx, st, owner, prev, l)
			if err != nil {
				return nil, err
			}
			changes = append(changes, change)
		}
	}
	return changes, nil
}

// Clear deletes the metadata row for (owner, field) when one exists. A missing
// row, or a missing owner, returns no changes. The caller records the returned
// changes.
func Clear(tx *database.Tx, userID []byte, owner Owner, fieldID []byte) ([]rowchange.Change, error) {
	st, err := storeFor(owner)
	if err != nil {
		return nil, err
	}
	if tx == nil || len(fieldID) != 16 {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}

	prev, err := getPairTx(tx.Tx, st, owner, fieldID)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	change, err := deleteValueTx(tx.Tx, st, prev)
	if err != nil {
		return nil, err
	}
	return []rowchange.Change{change}, nil
}

// DismissSuggestion hides one empty field of an owner's board for that owner:
// a suggestion, or a field the type's citation formats read. The caller records
// the returned changes.
//
// A field the formats need is refused (ErrInvalid, with the field's wire id as
// params[0]): a needed field always shows. A field that already holds a value
// stays visible, so the call is a no-op rather than an error, and so is an
// already-dismissed field; both return no changes. Any other empty field is
// dismissed.
func DismissSuggestion(tx *database.Tx, userID []byte, owner Owner, fieldID []byte) ([]rowchange.Change, error) {
	st, err := storeFor(owner)
	if err != nil {
		return nil, err
	}
	if tx == nil || len(fieldID) != 16 {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}

	if err := requireOwner(tx.Tx, st, owner); err != nil {
		return nil, err
	}
	if _, err := loadFields(tx.Tx, [][]byte{fieldID}); err != nil {
		return nil, err
	}

	_, err = getPairTx(tx.Tx, st, owner, fieldID)
	switch {
	case err == nil:
		return nil, nil
	case !errors.Is(err, sql.ErrNoRows):
		return nil, err
	}

	need, err := needOfTx(tx.Tx, owner, fieldID)
	if err != nil {
		return nil, err
	}
	if need == citationformat.NeedNeeded {
		return nil, ErrInvalid.WithParams(database.UUIDString(fieldID))
	}

	prev, err := getLayoutTx(tx.Tx, st, owner, fieldID)
	had := true
	if errors.Is(err, sql.ErrNoRows) {
		had = false
	} else if err != nil {
		return nil, err
	}
	if had && prev.Dismissed {
		return nil, nil
	}

	if _, err := tx.Exec(st.layoutDismiss, owner.ID, fieldID, owner.ID); err != nil {
		return nil, mapConstraint(err)
	}
	if !had {
		ch, err := readLayoutCreated(tx.Tx, st, owner, fieldID)
		if err != nil {
			return nil, err
		}
		return []rowchange.Change{ch}, nil
	}
	return []rowchange.Change{layoutChange(st, owner, fieldID, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{
		"dismissed": {Old: false, New: true},
	})}, nil
}

// Reorder rewrites the owner's field order as 0..n-1 over fieldIDs. The caller
// records the returned changes. Fields left out of the list keep their rows and
// sort after the listed ones in ListWorkspace. Dismissed flags are preserved.
// An order that already matches returns no changes.
func Reorder(tx *database.Tx, userID []byte, owner Owner, fieldIDs [][]byte) ([]rowchange.Change, error) {
	st, err := storeFor(owner)
	if err != nil {
		return nil, err
	}
	if tx == nil || len(fieldIDs) == 0 {
		return nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, err
	}
	if _, err := checkFieldIDs(fieldIDs); err != nil {
		return nil, err
	}

	if err := requireOwner(tx.Tx, st, owner); err != nil {
		return nil, err
	}
	if _, err := loadFields(tx.Tx, fieldIDs); err != nil {
		return nil, err
	}

	var changes []rowchange.Change
	for i, fieldID := range fieldIDs {
		prev, err := getLayoutTx(tx.Tx, st, owner, fieldID)
		had := true
		if errors.Is(err, sql.ErrNoRows) {
			had = false
		} else if err != nil {
			return nil, err
		}
		if had && prev.SortOrder == i {
			continue
		}
		if _, err := tx.Exec(st.layoutOrder, owner.ID, fieldID, i); err != nil {
			return nil, mapConstraint(err)
		}
		if !had {
			ch, err := readLayoutCreated(tx.Tx, st, owner, fieldID)
			if err != nil {
				return nil, err
			}
			changes = append(changes, ch)
			continue
		}
		changes = append(changes, layoutChange(st, owner, fieldID, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{
			"sort_order": {Old: prev.SortOrder, New: i},
		}))
	}
	return changes, nil
}

// stored is what an owner holds, with the row ids and old text the change rows
// need: values by field id, layout by sort_order then field id.
type stored struct {
	values []Row
	layout []LayoutRow
}

// readOwnerTx reads what the owner holds. It reads rows, not the owner, so a
// missing owner holds nothing.
func readOwnerTx(tx *sql.Tx, st *store, owner Owner) (stored, error) {
	owners := []Owner{owner}
	values, err := listByOwners(tx, owners)
	if err != nil {
		return stored{}, err
	}
	layout, err := listLayoutByOwners(tx, owners)
	if err != nil {
		return stored{}, err
	}
	return stored{values: values, layout: layout[owner.key()]}, nil
}

// ReadDraftTx returns what the owner holds as a Draft: its values in field-id
// order and its layout rows by sort_order then field id. An owner with no row
// holds nothing, so the Draft is empty and there is no error.
func ReadDraftTx(tx *sql.Tx, owner Owner) (Draft, error) {
	drafts, err := ReadDraftsTx(tx, []Owner{owner})
	if err != nil {
		return Draft{}, err
	}
	return drafts[0], nil
}

// ReadDraftsTx is ReadDraftTx over many owners in one read of values and one of
// layout per level: the draft at index i is owners[i]'s, and a repeated owner
// gets the same draft. No owners returns nil without a query. An owner at a
// level with no store is ErrInvalid before any query.
func ReadDraftsTx(tx *sql.Tx, owners []Owner) ([]Draft, error) {
	for _, o := range owners {
		if _, err := storeFor(o); err != nil {
			return nil, err
		}
	}
	if tx == nil {
		return nil, ErrInvalid
	}
	if len(owners) == 0 {
		return nil, nil
	}
	values, err := readByOwners(tx, owners)
	if err != nil {
		return nil, err
	}
	layout, err := listLayoutByOwners(tx, owners)
	if err != nil {
		return nil, err
	}
	held := GroupByOwner(values)
	out := make([]Draft, len(owners))
	for i, o := range owners {
		out[i] = Draft{Values: inputsOf(held[o.key()]), Layout: layout[o.key()]}
	}
	return out, nil
}

// inputsOf is rows as a Draft's values, in the order given; no rows is nil.
func inputsOf(rows []Row) []Input {
	if len(rows) == 0 {
		return nil
	}
	out := make([]Input, len(rows))
	for i, r := range rows {
		out[i] = Input{FieldID: r.FieldID, ValueText: r.ValueText, Mark: r.Mark}
	}
	return out
}

// ListByOwnersTx returns the values of many owners on an open transaction,
// each mark settled for its text (readByOwners), one query per level: each
// owner's rows by field id, the owners in the order of their ids within a
// level, each row carrying its Owner. A repeated owner counts once. No owners
// returns nil without a query. An owner at a level with no store is ErrInvalid
// before any query.
func ListByOwnersTx(tx *sql.Tx, owners []Owner) ([]Row, error) {
	for _, o := range owners {
		if _, err := storeFor(o); err != nil {
			return nil, err
		}
	}
	if tx == nil {
		return nil, ErrInvalid
	}
	if len(owners) == 0 {
		return nil, nil
	}
	return readByOwners(tx, owners)
}

// readByOwners is listByOwners as a read returns it: each row's mark settled
// for its text (settledMark), as normalizeFor settles a write's. The writes
// read listByOwners, so their changes diff against the stored pair.
func readByOwners(q database.Querier, owners []Owner) ([]Row, error) {
	rows, err := listByOwners(q, owners)
	for i := range rows {
		rows[i].Mark = settledMark(rows[i].ValueText, rows[i].Mark)
	}
	return rows, err
}

// listByOwners reads the stored values of the owners, one query per level, each
// owner's rows by field id. The owners must already have passed storeFor.
func listByOwners(q database.Querier, owners []Owner) ([]Row, error) {
	var out []Row
	err := eachLevel(owners, func(st *store, ids [][]byte) error {
		return sqlbatch.Query(q, st.listIn, st.listSuffix, nil, ids, func(rows *sql.Rows) error {
			r, err := scanRow(rows, st)
			if err != nil {
				return err
			}
			out = append(out, r)
			return nil
		})
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// listLayoutByOwners reads the layout rows of the owners, one query per level
// and batch, keyed by Owner.key and ordered by sort_order then field id. The
// owners must already have passed storeFor.
func listLayoutByOwners(q database.Querier, owners []Owner) (map[string][]LayoutRow, error) {
	out := make(map[string][]LayoutRow)
	err := eachLevel(owners, func(st *store, ids [][]byte) error {
		return sqlbatch.Query(q, st.layoutListIn, st.layoutListSuffix, nil, ids, func(rows *sql.Rows) error {
			var ownerID []byte
			var l LayoutRow
			var dismissed int
			if err := rows.Scan(&ownerID, &l.FieldID, &l.SortOrder, &dismissed); err != nil {
				return err
			}
			l.Dismissed = dismissed == 1
			k := Owner{Level: st.level, ID: ownerID}.key()
			out[k] = append(out[k], l)
			return nil
		})
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// eachLevel calls fn for each level that keeps metadata and has owners, with
// the level's store and its distinct owner ids in byte order. SQLite orders
// BLOBs by memcmp, so a query that orders by owner id, run batch by batch over
// these ids, returns rows in one order across the batches.
func eachLevel(owners []Owner, fn func(st *store, ids [][]byte) error) error {
	for _, level := range vocabkey.Levels() {
		st := stores[level]
		if st == nil {
			continue
		}
		ids := idsAt(owners, level)
		if len(ids) == 0 {
			continue
		}
		sort.Slice(ids, func(i, j int) bool { return bytes.Compare(ids[i], ids[j]) < 0 })
		if err := fn(st, ids); err != nil {
			return err
		}
	}
	return nil
}

// idsAt is the distinct ids of the owners at one level.
func idsAt(owners []Owner, level vocabkey.Level) [][]byte {
	var ids [][]byte
	for _, o := range owners {
		if o.Level == level {
			ids = append(ids, o.ID)
		}
	}
	return database.UniqueBlobIDs(ids)
}

// ListWorkspace returns the owner's board entries: the type's suggestions, the
// fields its citation formats head, and any extra stored values, filtered and
// ordered by the owner's layout. A missing owner is ErrInvalid.
//
// A dismissed field is omitted while it holds no value, unless its formats need
// it. Once the owner has any layout row the entries come back in layout order,
// with fields that have no row yet sorting after them in suggestion, head, then
// extra order; an owner with no layout at all keeps that original order. Each
// entry carries what the formats ask of it (Annotation).
func ListWorkspace(c *database.Catalog, owner Owner) ([]WorkspaceEntry, error) {
	boards, err := ListWorkspaces(c, []Owner{owner})
	if err != nil {
		return nil, err
	}
	return boards[0].Entries, nil
}

// ListWorkspaces is ListWorkspace over many owners in one read transaction: the
// board at index i is owners[i]'s, and a repeated owner gets the same board. A
// Source owner's board also carries what its type asks of the Source date.
// No owners returns nil without opening a transaction. An owner at a level with no store, or one that does not exist, is ErrInvalid.
func ListWorkspaces(c *database.Catalog, owners []Owner) ([]Board, error) {
	for _, o := range owners {
		if _, err := storeFor(o); err != nil {
			return nil, err
		}
	}
	if len(owners) == 0 {
		return nil, nil
	}
	var out []Board
	err := c.Read(func(tx *sql.Tx) (err error) {
		out, err = listWorkspacesOf(tx, owners)
		return err
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// listWorkspacesOf is ListWorkspaces on an open read transaction.
func listWorkspacesOf(tx *sql.Tx, owners []Owner) ([]Board, error) {
	byOwner, err := listWorkspaces(tx, owners)
	if err != nil {
		return nil, err
	}
	out := make([]Board, len(owners))
	for i, o := range owners {
		out[i] = byOwner[o.key()]
	}
	return out, nil
}

// NewSource is a board's Source that has no row yet: Copy Source's sheet.
type NewSource struct {
	SourceTypeID []byte // required; the type must exist
	// SeedSourceID, when set, is the Source whose stored metadata the new one
	// starts from (the original); DraftBoard.Draft is laid over it.
	SeedSourceID []byte
	// Date and DateMark are the date as the sheet holds it (nil: undated), read
	// as sources.CitationDateOf reads them. They are not validated here: a
	// half-typed date must not fail the read, and the write refuses it.
	Date     *datevalue.Value
	DateMark valuemark.Mark
}

// DraftBoard is what ListDraftWorkspace reads a board for: an owner at Level
// that is new (Parents, the owners directly above it; or NewSource, for a level
// with none above it) or existing (Owner), and the draft a sheet holds for it.
type DraftBoard struct {
	Level vocabkey.Level
	// NewSource is set exactly when Level has no level above it, with no Parents
	// and no Owner: the board of a Source that has no row yet.
	NewSource *NewSource
	// Parents are the owners directly above a new owner, one per level of its
	// level's ups, in any order. Empty with Owner.
	Parents []Owner
	// Owner is an existing owner at Level, whose row names what is above it.
	Owner *Owner
	// Draft, when set, is laid over what the owner holds (OverlayTx): nothing for
	// a new owner. Nil leaves the stored metadata as it is.
	Draft *Draft
}

// ListDraftWorkspace is the board a sheet shows for an owner it is editing or
// creating: the type's suggestions, then the fields its formats head there,
// each annotated against the values the draft would leave (the owner's stored
// ones with b.Draft laid over them by OverlayTx, normalized as Apply would) and
// against what the owner's ancestors and the Source's date hold, as the saved
// board is after Apply saves that draft. A new owner (Parents) holds nothing
// until the draft; an existing owner (Owner) holds what is stored. The entries
// carry the draft's values. It returns the Board, not only its entries, because
// a Source's board carries the date's annotation.
//
// A new Source (NewSource) is laid out against the type it names, holding what
// its seed Source holds (nothing without one) with the draft over it, and the
// date it names.
//
// A NewSource at a level with a level above it, a missing NewSource at one with
// none, a type or seed that does not exist, parents that do not match its ups,
// a parent or an owner that does not exist, parents of different Sources, an
// owner with parents, or an owner whose level is not Level is ErrInvalid. A
// draft Apply would refuse is refused as Apply refuses it.
func ListDraftWorkspace(c *database.Catalog, b DraftBoard) (Board, error) {
	st, ok := stores[b.Level]
	if !ok {
		return Board{}, ErrInvalid
	}
	parents := b.Parents
	switch {
	case b.NewSource != nil:
		if len(st.ups) != 0 || b.Owner != nil || len(parents) != 0 {
			return Board{}, ErrInvalid
		}
	case b.Owner != nil:
		if len(parents) != 0 || b.Owner.Level != b.Level {
			return Board{}, ErrInvalid
		}
		if _, err := storeFor(*b.Owner); err != nil {
			return Board{}, err
		}
	case len(st.ups) == 0:
		return Board{}, ErrInvalid
	default:
		if len(parents) != len(st.ups) {
			return Board{}, ErrInvalid
		}
		seenLevel := make(map[vocabkey.Level]struct{}, len(parents))
		for _, p := range parents {
			if _, err := storeFor(p); err != nil {
				return Board{}, err
			}
			if !slices.Contains(st.ups, p.Level) {
				return Board{}, ErrInvalid
			}
			if _, dup := seenLevel[p.Level]; dup {
				return Board{}, ErrInvalid
			}
			seenLevel[p.Level] = struct{}{}
		}
	}
	var out Board
	err := c.Read(func(tx *sql.Tx) (err error) {
		out, err = draftWorkspaceTx(tx, b)
		return err
	})
	if err != nil {
		return Board{}, err
	}
	return out, nil
}

// draftWorkspaceTx is ListDraftWorkspace on an open read transaction, after
// its checks of b.
func draftWorkspaceTx(tx *sql.Tx, b DraftBoard) (Board, error) {
	parents := b.Parents
	var err error
	var board ownerAbove
	var held Draft
	switch {
	case b.NewSource != nil:
		if board, held, err = newSourceBoard(tx, b.Level, *b.NewSource); err != nil {
			return Board{}, err
		}
	case b.Owner != nil:
		read, err := readAbove(tx, []Owner{*b.Owner})
		if err != nil {
			return Board{}, err
		}
		board = read[b.Owner.key()]
		if held, err = ReadDraftTx(tx, *b.Owner); err != nil {
			return Board{}, err
		}
	default:
		read, err := readAbove(tx, parents)
		if err != nil {
			return Board{}, err
		}
		// The new owner has no row: its up columns would name its parents.
		board = ownerAbove{
			owner: Owner{Level: b.Level},
			upIDs: make(map[vocabkey.Level][]byte, len(parents)),
		}
		for i, p := range parents {
			a := read[p.key()]
			if i == 0 {
				board.typeID, board.sourceID = a.typeID, a.sourceID
			} else if !bytes.Equal(a.sourceID, board.sourceID) {
				return Board{}, ErrInvalid
			}
			board.upIDs[p.Level] = p.ID
		}
	}
	laid, err := OverlayTx(tx, held, b.Draft)
	if err != nil {
		return Board{}, err
	}
	board.draft = &laid
	boards, err := buildBoards(tx, []ownerAbove{board})
	if err != nil {
		return Board{}, err
	}
	return boards[0], nil
}

// newSourceBoard is the owner of a new Source's board and what it starts from:
// the named type, which must exist, the date the sheet holds in place of a Source
// row's, and the seed Source's stored metadata when one is named (which must
// exist), else nothing. The board has no ancestors and no Source id.
func newSourceBoard(tx *sql.Tx, level vocabkey.Level, n NewSource) (ownerAbove, Draft, error) {
	if _, err := sourcetypes.GetByIDTx(tx, n.SourceTypeID); err != nil {
		if errors.Is(err, sourcetypes.ErrInvalid) || errors.Is(err, sql.ErrNoRows) {
			return ownerAbove{}, Draft{}, ErrInvalid
		}
		return ownerAbove{}, Draft{}, err
	}
	var held Draft
	if n.SeedSourceID != nil {
		seed := Owner{Level: level, ID: n.SeedSourceID}
		st, err := storeFor(seed)
		if err != nil {
			return ownerAbove{}, Draft{}, err
		}
		if err := requireOwner(tx, st, seed); err != nil {
			return ownerAbove{}, Draft{}, err
		}
		if held, err = ReadDraftTx(tx, seed); err != nil {
			return ownerAbove{}, Draft{}, err
		}
	}
	date := sources.CitationDateOf(n.Date, n.DateMark)
	return ownerAbove{owner: Owner{Level: level}, typeID: n.SourceTypeID, date: &date}, held, nil
}

// typeLevel keys what is read once per Source type and level.
type typeLevel struct {
	typeID string
	level  vocabkey.Level
}

// readTypeNeedsAndSuggestions reads the formats' requirements of every distinct type once,
// the needs of each distinct (type, level), and the suggestions of every
// distinct type in one read: a type's one list is every board's suggestions at
// every level, keyed by string(type id), a type with none absent.
func readTypeNeedsAndSuggestions(tx *sql.Tx, keys []typeLevel) (map[typeLevel]levelNeeds, map[string][]sourcevocab.Suggestion, error) {
	var typeIDs [][]byte
	seenType := make(map[string]struct{}, len(keys))
	for _, k := range keys {
		if _, dup := seenType[k.typeID]; !dup {
			seenType[k.typeID] = struct{}{}
			typeIDs = append(typeIDs, []byte(k.typeID))
		}
	}
	reqs, err := sourcetypes.RequirementsTx(tx, typeIDs)
	if err != nil {
		return nil, nil, err
	}
	suggestionsOf, err := sourcevocab.ListSuggestionsTx(tx, typeIDs)
	if err != nil {
		return nil, nil, err
	}
	needs := make(map[typeLevel]levelNeeds, len(keys))
	for _, k := range keys {
		if _, ok := needs[k]; !ok {
			needs[k] = needsAt(reqs[k.typeID], k.level)
		}
	}
	return needs, suggestionsOf, nil
}

// listWorkspaces is ListWorkspace over many owners, keyed by Owner.key: each
// owner read with its type and what is above it (readAbove), then built
// (buildBoards).
func listWorkspaces(tx *sql.Tx, owners []Owner) (map[string]Board, error) {
	var uniq []Owner
	seenOwner := make(map[string]struct{}, len(owners))
	for _, o := range owners {
		if _, err := storeFor(o); err != nil {
			return nil, err
		}
		if _, dup := seenOwner[o.key()]; dup {
			continue
		}
		seenOwner[o.key()] = struct{}{}
		uniq = append(uniq, o)
	}
	read, err := readAbove(tx, uniq)
	if err != nil {
		return nil, err
	}
	boards := make([]ownerAbove, len(uniq))
	for i, o := range uniq {
		boards[i] = read[o.key()]
	}
	built, err := buildBoards(tx, boards)
	if err != nil {
		return nil, err
	}
	out := make(map[string]Board, len(uniq))
	for i, o := range uniq {
		out[o.key()] = built[i]
	}
	return out, nil
}

// readAboveFound reads each owner's Source type, Source and up ids, one query
// per level per batch, keyed by Owner.key. An owner with no row is absent.
func readAboveFound(tx *sql.Tx, owners []Owner) (map[string]ownerAbove, error) {
	out := make(map[string]ownerAbove, len(owners))
	err := eachLevel(owners, func(st *store, ids [][]byte) error {
		return typesIn(tx, st, ids, func(a ownerAbove) { out[a.owner.key()] = a })
	})
	if err != nil {
		return nil, err
	}
	return out, nil
}

// readAbove is readAboveFound, with an owner that has no row ErrInvalid.
func readAbove(tx *sql.Tx, owners []Owner) (map[string]ownerAbove, error) {
	out, err := readAboveFound(tx, owners)
	if err != nil {
		return nil, err
	}
	for _, o := range owners {
		if _, ok := out[o.key()]; !ok {
			return nil, ErrInvalid
		}
	}
	return out, nil
}

// buildBoards is one board per entry, in the order given, saved or draft: the
// suggestions once per distinct type, the formats' requirements and their heads
// once per distinct (type, level), the values of each owner and of every owner
// above it (each once), the layout, each distinct Source, and every field a
// board names in one read each. A board with a draft reads none of its own
// owner's values or layout from the catalog: the draft's are its own.
func buildBoards(tx *sql.Tx, boards []ownerAbove) ([]Board, error) {
	var own []Owner
	all := make([]Owner, 0, len(boards))
	seenOwner := make(map[string]struct{}, len(boards))
	add := func(o Owner) {
		if _, dup := seenOwner[o.key()]; !dup {
			seenOwner[o.key()] = struct{}{}
			all = append(all, o)
		}
	}
	keys := make([]typeLevel, 0, len(boards))
	for _, b := range boards {
		if b.draft == nil {
			own = append(own, b.owner)
			add(b.owner)
		}
		for _, a := range b.ancestors() {
			add(a)
		}
		keys = append(keys, typeLevel{string(b.typeID), b.owner.Level})
	}
	needsOf, suggestionsOf, err := readTypeNeedsAndSuggestions(tx, keys)
	if err != nil {
		return nil, err
	}
	valueRows, err := readByOwners(tx, all)
	if err != nil {
		return nil, err
	}
	rowsOf := GroupByOwner(valueRows)
	if err := readBuiltinsTx(tx, boards); err != nil {
		return nil, err
	}
	layoutOf, err := listLayoutByOwners(tx, own)
	if err != nil {
		return nil, err
	}
	for _, b := range boards {
		if b.draft != nil {
			rowsOf[b.owner.key()] = draftRows(b.owner, *b.draft)
			layoutOf[b.owner.key()] = b.draft.Layout
		}
	}

	var extraIDs [][]byte
	for _, b := range boards {
		inSuggestions := make(map[string]struct{})
		for _, s := range suggestionsOf[string(b.typeID)] {
			inSuggestions[string(s.Field.ID)] = struct{}{}
		}
		for _, v := range rowsOf[b.owner.key()] {
			if _, ok := inSuggestions[string(v.FieldID)]; !ok {
				extraIDs = append(extraIDs, v.FieldID)
			}
		}
	}
	wanted := slices.Clone(extraIDs)
	for _, ln := range needsOf {
		wanted = append(wanted, ln.fieldIDs()...)
	}
	fields, err := metadatafields.MapByIDsTx(tx, wanted)
	if err != nil {
		return nil, err
	}
	if err := requireFields(fields, extraIDs); err != nil {
		return nil, err
	}

	out := make([]Board, len(boards))
	for i, b := range boards {
		k := typeLevel{string(b.typeID), b.owner.Level}
		ln := needsOf[k]
		r := ValuesOf(rowsOf, b.path(), fields)
		above := r.Without(b.owner.Level)
		out[i] = Board{Entries: buildEntries(boardInput{
			suggestions: suggestionsOf[k.typeID],
			values:      rowsOf[b.owner.key()],
			layout:      layoutOf[b.owner.key()],
			needs:       ln,
			fields:      fields,
			resolver:    r,
			above:       above,
		})}
		if b.owner.Level == vocabkey.LevelSource {
			out[i].Date = annotate(ln, citationformat.SourceDate, r, above, fields)
		}
	}
	return out, nil
}

// draftRows is a draft's values as the rows a board is built from: each owned by
// owner, with no row id, its mark as it is (already settled: by ReadDraftTx
// through readByOwners, or settled by normalizeDraftTx), in field-id order, the
// order a stored owner's rows come in.
func draftRows(owner Owner, d Draft) []Row {
	rows := make([]Row, len(d.Values))
	for i, in := range d.Values {
		rows[i] = Row{
			Owner:     owner,
			FieldID:   in.FieldID,
			ValueText: in.ValueText,
			Mark:      in.Mark,
		}
	}
	sort.SliceStable(rows, func(i, j int) bool { return bytes.Compare(rows[i].FieldID, rows[j].FieldID) < 0 })
	return rows
}

// boardInput is what one owner's board is built from.
type boardInput struct {
	suggestions []sourcevocab.Suggestion
	values      []Row
	layout      []LayoutRow
	needs       levelNeeds
	// fields holds the rows of the extras' fields and of the heads and
	// alternatives the formats name; a head with no row is dropped.
	fields   map[string]metadatafields.Field
	resolver citationformat.Resolver
	// above answers as the resolver does with the owner's own level left out:
	// what the owner's ancestors hold.
	above CitationValues
}

// buildEntries is the owner's board at one level: the type's suggestions, then
// each field the formats head that is neither suggested nor valued (empty), then
// the valued extras, each once and each annotated; a dismissed field with no
// value is left out unless its formats need it; then the layout's order.
func buildEntries(in boardInput) []WorkspaceEntry {
	layoutRows := make(map[string]LayoutRow, len(in.layout))
	maxOrder := -1
	for _, l := range in.layout {
		layoutRows[string(l.FieldID)] = l
		if l.SortOrder > maxOrder {
			maxOrder = l.SortOrder
		}
	}
	byField := rowsByField(in.values)
	annotation := func(fieldID []byte) Annotation {
		id, err := uuid.FromBytes(fieldID)
		if err != nil {
			return Annotation{}
		}
		return annotate(in.needs, citationformat.Target{Field: citationformat.FieldRef{ID: id}}, in.resolver, in.above, in.fields)
	}
	// place sets what every emitted entry carries beside its own value.
	place := func(e WorkspaceEntry) WorkspaceEntry {
		id, err := uuid.FromBytes(e.Field.ID)
		if err != nil {
			return e
		}
		if row, ok := in.above.Nearest(id); ok {
			e.Inherited = &row
		}
		_, head := in.needs.heads[id]
		e.StaysWithoutValue = e.Suggested || head
		// listTargets is empty on a Source board, so no entry there is flagged.
		if t, listed := in.needs.listTargets[id]; listed && e.Value != nil {
			e.ListBelow = !citationformat.Met([]citationformat.Target{t}, in.above)
		}
		return e
	}
	hidden := func(key string, note Annotation) bool {
		return note.Need != citationformat.NeedNeeded && layoutRows[key].Dismissed
	}

	entries := make([]WorkspaceEntry, 0, len(in.suggestions)+len(in.values))
	seen := make(map[string]struct{}, len(in.suggestions))
	for _, s := range in.suggestions {
		key := string(s.Field.ID)
		seen[key] = struct{}{}
		entry := WorkspaceEntry{Field: s.Field, Suggested: true, SortOrder: s.SortOrder, Annotation: annotation(s.Field.ID)}
		if v, ok := byField[key]; ok {
			entry.Value = &v
		}
		if entry.Value == nil && hidden(key, entry.Annotation) {
			continue
		}
		entries = append(entries, place(entry))
	}
	for _, id := range in.needs.order {
		key := string(id[:])
		field, ok := in.fields[key]
		if _, done := seen[key]; done || !ok {
			continue
		}
		if _, valued := byField[key]; valued {
			continue
		}
		seen[key] = struct{}{}
		entry := WorkspaceEntry{Field: field, Annotation: annotation(field.ID)}
		if hidden(key, entry.Annotation) {
			continue
		}
		entries = append(entries, place(entry))
	}
	for _, v := range in.values {
		if _, ok := seen[string(v.FieldID)]; ok {
			continue
		}
		v := v
		entries = append(entries, place(WorkspaceEntry{
			Field:      in.fields[string(v.FieldID)],
			Value:      &v,
			Suggested:  false,
			SortOrder:  0,
			Annotation: annotation(v.FieldID),
		}))
	}

	if len(layoutRows) > 0 {
		fallback := maxOrder + 1
		for i := range entries {
			if l, ok := layoutRows[string(entries[i].Field.ID)]; ok {
				entries[i].SortOrder = l.SortOrder
				continue
			}
			entries[i].SortOrder = fallback + i
		}
		sort.SliceStable(entries, func(i, j int) bool { return entries[i].SortOrder < entries[j].SortOrder })
	}
	return entries
}

// settledMark is mark settled against text (valuemark.Settle), blank text
// counting as none. Reads and writes settle through it.
func settledMark(text string, mark valuemark.Mark) valuemark.Mark {
	return valuemark.Settle(mark, strings.TrimSpace(text) != "")
}

// normalizeFor trims text, settles the mark against it (settledMark), and
// normalizes the text for the field's type. It returns the field's Input: an
// unknown value has no text, so its text is "". A refused value is ErrInvalid
// with the field's wire id as its param.
func normalizeFor(field metadatafields.Field, text string, mark valuemark.Mark) (Input, error) {
	trimmed := strings.TrimSpace(text)
	mark = settledMark(trimmed, mark)
	if mark.Unknown {
		return Input{FieldID: field.ID, Mark: mark}, nil
	}
	n, err := normalizeValue(field.DataType, trimmed)
	if err != nil {
		return Input{}, ErrInvalid.WithParams(database.UUIDString(field.ID))
	}
	return Input{FieldID: field.ID, ValueText: n, Mark: mark}, nil
}

func normalizeValue(dataType, valueText string) (string, error) {
	if valueText == "" {
		return "", ErrInvalid
	}
	switch dataType {
	case metadatafields.DataTypeText:
		return valueText, nil
	case metadatafields.DataTypeURL:
		canon, err := urlshape.Canonical(valueText)
		if err != nil {
			return "", ErrInvalid
		}
		return canon, nil
	default:
		return "", ErrInvalid
	}
}

func scanRow(row database.Scanner, st *store) (Row, error) {
	var r Row
	var ownerID []byte
	var unknown, supplied int
	if err := row.Scan(&r.ID, &ownerID, &r.FieldID, &r.ValueText, &unknown, &supplied); err != nil {
		return Row{}, err
	}
	r.Mark = valuemark.Mark{Unknown: unknown == 1, Supplied: supplied == 1}
	r.Owner = Owner{Level: st.level, ID: ownerID}
	return r, nil
}

func getPairTx(tx *sql.Tx, st *store, owner Owner, fieldID []byte) (Row, error) {
	return scanRow(tx.QueryRow(st.getPair, owner.ID, fieldID), st)
}

func scanLayoutRow(row database.Scanner) (LayoutRow, error) {
	var l LayoutRow
	var dismissed int
	if err := row.Scan(&l.FieldID, &l.SortOrder, &dismissed); err != nil {
		return LayoutRow{}, err
	}
	l.Dismissed = dismissed == 1
	return l, nil
}

func getLayoutTx(tx *sql.Tx, st *store, owner Owner, fieldID []byte) (LayoutRow, error) {
	return scanLayoutRow(tx.QueryRow(st.layoutGet, owner.ID, fieldID))
}

// loadFields reads the fields with the given ids in one query, keyed by id; an
// id with no field is ErrInvalid.
func loadFields(tx *sql.Tx, ids [][]byte) (map[string]metadatafields.Field, error) {
	out, err := metadatafields.MapByIDsTx(tx, ids)
	if err != nil {
		return nil, err
	}
	if err := requireFields(out, ids); err != nil {
		return nil, err
	}
	return out, nil
}

// requireFields is ErrInvalid when an id has no field in the map.
func requireFields(fields map[string]metadatafields.Field, ids [][]byte) error {
	for _, id := range ids {
		if _, ok := fields[string(id)]; !ok {
			return ErrInvalid
		}
	}
	return nil
}

func boolInt(b bool) int {
	if b {
		return 1
	}
	return 0
}

func mapConstraint(err error) error {
	if database.IsConstraintViolation(err) {
		return ErrInvalid
	}
	return err
}
