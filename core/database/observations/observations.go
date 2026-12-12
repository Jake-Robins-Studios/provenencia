// Package observations stores Interpretation Observation rows and notes.
package observations

import (
	"bytes"
	"database/sql"
	"errors"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/database/observationrow"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/connectrules"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/datevalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/namevalues"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/google/uuid"
)

var (
	ErrInvalid    = apperr.New(apperr.CodeObservationsInvalid, apperr.KindUser)
	ErrEdgeLocked = apperr.New(apperr.CodeObservationsEdgeLocked, apperr.KindConflict)
	ErrInUse      = apperr.New(apperr.CodeObservationsInUse, apperr.KindConflict)
	ErrOtherGraph = apperr.New(apperr.CodeObservationsOtherGraph, apperr.KindUser)
	// ErrPictureOffPage refuses a move of a picture to a Citation off its page.
	ErrPictureOffPage = apperr.New(apperr.CodeObservationsPictureOffPage, apperr.KindUser)
)

// InsertOptions controls engine-locked edge Observation writes.
type InsertOptions struct {
	AllowEdgeRows bool
}

const (
	PolarityPositive = "positive"
	PolarityNegative = "negative"

	sqlInsert = `INSERT INTO observations (
		id, ref, citation_id, subject_id, property_id, polarity,
		value_text, value_integer, value_boolean, value_date_id, value_name_id, value_subject_id, value_term_id,
		value_depiction_id
	) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`

	sqlInsertNote = `INSERT INTO observation_notes (id, observation_id, body) VALUES (?, ?, ?)`

	sqlCitationExists = `SELECT 1 FROM citations WHERE id = ?`
	sqlSubjectType    = `SELECT subject_type_id FROM subjects WHERE id = ?`
	sqlSubjectTypeKey = `SELECT t.key, t.origin FROM subjects s
		JOIN subject_types t ON t.id = s.subject_type_id
		WHERE s.id = ?`
	sqlGetRow                 = `SELECT ` + observationrow.Columns + ` FROM observations WHERE id = ?`
	sqlListNotesByObservation = `SELECT id, body FROM observation_notes WHERE observation_id = ? ORDER BY rowid`
	sqlDeleteNote             = `DELETE FROM observation_notes WHERE id = ?`
	sqlCitationGraph          = `SELECT graph_id FROM citations WHERE id = ?`
	sqlBindingExists          = `SELECT 1 FROM subject_type_properties WHERE subject_type_id = ? AND property_id = ?`
	sqlTermOnProperty         = `SELECT 1 FROM property_terms WHERE id = ? AND property_id = ?`
	sqlPropertyGet            = `SELECT id, key, origin, label, COALESCE(description, ''), value_type
		FROM properties WHERE id = ?`

	sqlCountBySubjectOrValue = `SELECT COUNT(*) FROM observations
		WHERE subject_id = ? OR value_subject_id = ?`
)

// Observation is one observations row.
type Observation = observationrow.Row

// Listed is an Observation plus Property summary for graph / card rows.
type Listed struct {
	Observation
	PropertyKey       string
	PropertyLabel     string
	PropertyValueType string
	// ValueTermLabel is the property_terms.label for value_term_id (empty when unset).
	ValueTermLabel string
	// ValueTermKey is the property_terms.key for value_term_id (empty when unset).
	ValueTermKey string
	// ValueTermOrigin is the property_terms.origin for value_term_id (empty when unset).
	ValueTermOrigin string
	// ValueNameForm is name_values.form for value_name_id (empty when unset).
	ValueNameForm string
	// Name is the joined name_values row plus parts when value_name_id is set.
	Name *namevalue.Value
	// ValueSubjectLabel is subjects.label for value_subject_id (empty when unset).
	ValueSubjectLabel string
	// Date is the joined date_values row when value_date_id is set.
	Date *datevalue.Value
	// Depiction is the joined depiction_values row when value_depiction_id is set.
	// An empty RegionJSON means the stored region is not a valid region of the
	// Citation's page; an empty ImageFileID means the stored image is not a
	// Go-stored PNG. Every later reader that returns a depiction (the source
	// graph's hydration) goes through depictionvalue.Readable.
	Depiction *depictionvalue.Value
}

// Input is one Observation write. ID empty inserts. ID set updates that row.
type Input struct {
	ID         []byte
	SubjectID  []byte
	PropertyID []byte
	Polarity   string // "" → positive
	propertymeta.Scalar
	Date           *datevalue.Value // when set, InsertTx inside the caller's tx
	ValueDateID    []byte           // existing date_values.id when Date is nil
	Name           *namevalue.Value
	ValueNameID    []byte
	ValueSubjectID []byte
	ValueTermID    []byte
	Depiction      *DepictionInput // staged by withStagedDepictions before the session
	// ValueDepictionID is the Observation's own depiction_values.id, kept on an
	// update that sets no Depiction. A value row has one owner.
	ValueDepictionID []byte
	Notes            []string
}

// AddToCitation appends ≥1 Observations to an existing Citation on tx.
// The caller records the returned changes.
func AddToCitation(tx *database.Tx, userID, citationID []byte, inputs []Input) ([]Observation, []rowchange.Change, error) {
	if tx == nil || len(citationID) != 16 || len(inputs) == 0 {
		return nil, nil, ErrInvalid
	}
	if err := database.RequireUserID(userID, ErrInvalid); err != nil {
		return nil, nil, err
	}

	var one int
	if err := tx.QueryRow(sqlCitationExists, citationID).Scan(&one); err != nil {
		if err == sql.ErrNoRows {
			return nil, nil, ErrInvalid
		}
		return nil, nil, err
	}
	return InsertManyTx(tx.Tx, citationID, inputs, InsertOptions{AllowEdgeRows: false})
}

// InsertManyTx inserts Observations for citationID inside an existing transaction.
// Returns rows and changes. The caller records the revision and recomputes.
func InsertManyTx(tx *sql.Tx, citationID []byte, inputs []Input, opts InsertOptions) ([]Observation, []rowchange.Change, error) {
	if tx == nil || len(citationID) != 16 || len(inputs) == 0 {
		return nil, nil, ErrInvalid
	}
	out := make([]Observation, 0, len(inputs))
	changes := make([]rowchange.Change, 0, len(inputs))
	for _, in := range inputs {
		obs, chs, err := insertOne(tx, citationID, in, opts)
		if err != nil {
			return nil, nil, err
		}
		out = append(out, obs)
		changes = append(changes, chs...)
	}
	return out, changes, nil
}

type resolvedValue struct {
	Text              string
	Integer           *int64
	Boolean           *bool
	DateID, NameID    []byte
	SubjectID, TermID []byte
	DepictionID       []byte
	// ValueChanges are the audit changes for the value rows this resolve wrote
	// (a date or name create or update; a depiction's image file create, when
	// new, then its depiction_value create), in write order.
	ValueChanges []rowchange.Change
}

// requireSameGraph refuses an Observation whose Subject or Subject value is
// not in the Evidence graph its Citation belongs to.
// A product reification (a source Subject) may be the value of a non-edge
// row in any graph.
func requireSameGraph(tx *sql.Tx, citationID, subjectID, valueSubjectID []byte, edge bool) error {
	graph, err := evidencegraphs.SubjectGraphTx(tx, subjectID)
	if err != nil {
		return mapMissing(err)
	}
	var citationGraph []byte
	if err := tx.QueryRow(sqlCitationGraph, citationID).Scan(&citationGraph); err != nil {
		return mapMissing(err)
	}
	if !bytes.Equal(citationGraph, graph) {
		return ErrOtherGraph
	}
	if len(valueSubjectID) == 0 {
		return nil
	}
	valueGraph, err := evidencegraphs.SubjectGraphTx(tx, valueSubjectID)
	if err != nil {
		return mapMissing(err)
	}
	if bytes.Equal(valueGraph, graph) {
		return nil
	}
	if !edge {
		key, origin, err := subjectTypeKeyTx(tx, valueSubjectID)
		if err != nil {
			return err
		}
		if origin == vocabkey.OriginProvenencia {
			if info, ok := subjectvocab.TypeByKey(key); ok && info.Role == subjectvocab.RoleReification {
				return nil
			}
		}
	}
	return ErrOtherGraph
}

// subjectTypeKeyTx reads a Subject's type key and origin; a missing Subject is
// ErrInvalid.
func subjectTypeKeyTx(tx *sql.Tx, subjectID []byte) (key, origin string, err error) {
	if err := tx.QueryRow(sqlSubjectTypeKey, subjectID).Scan(&key, &origin); err != nil {
		return "", "", mapMissing(err)
	}
	return key, origin, nil
}

// mapMissing turns a missing row into ErrInvalid.
func mapMissing(err error) error {
	if errors.Is(err, sql.ErrNoRows) || errors.Is(err, evidencegraphs.ErrInvalid) {
		return ErrInvalid
	}
	return err
}

// negationAllowed is false only for a negative Observation of a value type
// whose rule says it is not negatable: a yes/no says No with its value.
func negationAllowed(valueType, polarity string) bool {
	if polarity != PolarityNegative {
		return true
	}
	rule, ok := propertymeta.Rule(valueType)
	return !ok || rule.Negatable
}

func insertOne(tx *sql.Tx, citationID []byte, in Input, opts InsertOptions) (Observation, []rowchange.Change, error) {
	if len(in.ID) != 0 {
		return Observation{}, nil, ErrInvalid
	}
	polarity := strings.TrimSpace(in.Polarity)
	if polarity == "" {
		polarity = PolarityPositive
	}
	if polarity != PolarityPositive && polarity != PolarityNegative {
		return Observation{}, nil, ErrInvalid
	}
	if len(in.SubjectID) != 16 || len(in.PropertyID) != 16 {
		return Observation{}, nil, ErrInvalid
	}
	var subjectTypeID []byte
	if err := tx.QueryRow(sqlSubjectType, in.SubjectID).Scan(&subjectTypeID); err != nil {
		if err == sql.ErrNoRows {
			return Observation{}, nil, ErrInvalid
		}
		return Observation{}, nil, err
	}
	var one int
	if err := tx.QueryRow(sqlBindingExists, subjectTypeID, in.PropertyID).Scan(&one); err != nil {
		if err == sql.ErrNoRows {
			return Observation{}, nil, ErrInvalid
		}
		return Observation{}, nil, err
	}

	prop, err := getPropertyTx(tx, in.PropertyID)
	if err != nil {
		return Observation{}, nil, err
	}
	if !negationAllowed(prop.ValueType, polarity) {
		return Observation{}, nil, ErrInvalid
	}
	typeKey, _, err := subjectTypeKeyTx(tx, in.SubjectID)
	if err != nil {
		return Observation{}, nil, err
	}
	_, edge := connectrules.Edge(typeKey, prop.Key)
	if edge && !opts.AllowEdgeRows {
		return Observation{}, nil, ErrEdgeLocked
	}

	resolved, err := resolveValue(tx, citationID, prop.ValueType, in, nil)
	if err != nil {
		return Observation{}, nil, err
	}
	if err := requireSameGraph(tx, citationID, in.SubjectID, resolved.SubjectID, edge); err != nil {
		return Observation{}, nil, err
	}

	id, err := uuid.NewV7()
	if err != nil {
		return Observation{}, nil, err
	}
	idBytes := id[:]

	obsRef, err := database.InsertWithRef(database.Minter(ref.PrefixObservation), func(storedRef string) error {
		_, err := tx.Exec(
			sqlInsert,
			idBytes,
			storedRef,
			citationID,
			in.SubjectID,
			in.PropertyID,
			polarity,
			database.NullString(resolved.Text),
			database.NullInt64(resolved.Integer),
			database.NullBool(resolved.Boolean),
			database.NullBlob(resolved.DateID),
			database.NullBlob(resolved.NameID),
			database.NullBlob(resolved.SubjectID),
			database.NullBlob(resolved.TermID),
			database.NullBlob(resolved.DepictionID),
		)
		return err
	})
	if errors.Is(err, database.ErrRefsExhausted) {
		return Observation{}, nil, ErrInvalid
	}
	if err != nil {
		return Observation{}, nil, mapConstraint(err)
	}

	obs := Observation{
		ID:         append([]byte(nil), idBytes...),
		Ref:        obsRef,
		CitationID: append([]byte(nil), citationID...),
		SubjectID:  append([]byte(nil), in.SubjectID...),
		PropertyID: append([]byte(nil), in.PropertyID...),
		Polarity:   polarity,
	}
	applyResolved(&obs, resolved)

	changes := []rowchange.Change{rowchange.Created("observation", idBytes, obs.AuditFields())}
	changes = append(changes, resolved.ValueChanges...)

	for _, body := range in.Notes {
		body = strings.TrimSpace(body)
		if body == "" {
			continue
		}
		noteID, err := uuid.NewV7()
		if err != nil {
			return Observation{}, nil, err
		}
		if _, err := tx.Exec(sqlInsertNote, noteID[:], idBytes, body); err != nil {
			return Observation{}, nil, err
		}
		changes = append(changes, rowchange.Created("observation_note", noteID[:], map[string]any{
			"id":             noteID.String(),
			"observation_id": id.String(),
			"body":           body,
		}))
	}

	return obs, changes, nil
}

// applyResolved fills obs's value fields from a resolved value, for insert and
// update alike.
func applyResolved(obs *Observation, r resolvedValue) {
	if r.Text != "" {
		obs.Text = r.Text
		obs.HasText = true
	}
	if r.Integer != nil {
		obs.Integer = *r.Integer
		obs.HasInteger = true
	}
	if r.Boolean != nil {
		obs.Boolean = *r.Boolean
		obs.HasBoolean = true
	}
	obs.ValueDateID = append([]byte(nil), r.DateID...)
	obs.ValueNameID = append([]byte(nil), r.NameID...)
	obs.ValueSubjectID = append([]byte(nil), r.SubjectID...)
	obs.ValueTermID = append([]byte(nil), r.TermID...)
	obs.ValueDepictionID = append([]byte(nil), r.DepictionID...)
}

func resolveValue(tx *sql.Tx, citationID []byte, valueType string, in Input, existing *Observation) (resolvedValue, error) {
	switch valueType {
	case propertymeta.ValueTypeText:
		text := strings.TrimSpace(in.Text)
		if !in.HasText || text == "" || hasOtherScalars(in, "text") {
			return resolvedValue{}, ErrInvalid
		}
		return resolvedValue{Text: text}, nil
	case propertymeta.ValueTypeInteger:
		if !in.HasInteger || hasOtherScalars(in, "integer") {
			return resolvedValue{}, ErrInvalid
		}
		v := in.Integer
		return resolvedValue{Integer: &v}, nil
	case propertymeta.ValueTypeBoolean:
		if !in.HasBoolean || hasOtherScalars(in, "boolean") {
			return resolvedValue{}, ErrInvalid
		}
		v := in.Boolean
		return resolvedValue{Boolean: &v}, nil
	case propertymeta.ValueTypeDate:
		if hasOtherScalars(in, "date") {
			return resolvedValue{}, ErrInvalid
		}
		if in.Date != nil {
			var prevID []byte
			if existing != nil {
				prevID = existing.ValueDateID
			}
			dateID, ch, err := datevalues.PutTx(tx, prevID, *in.Date)
			if err != nil {
				return resolvedValue{}, err
			}
			resolved := resolvedValue{DateID: dateID}
			if ch != nil {
				resolved.ValueChanges = []rowchange.Change{*ch}
			}
			return resolved, nil
		}
		if len(in.ValueDateID) != 16 {
			return resolvedValue{}, ErrInvalid
		}
		return resolvedValue{DateID: in.ValueDateID}, nil
	case propertymeta.ValueTypeName:
		if hasOtherScalars(in, "name") {
			return resolvedValue{}, ErrInvalid
		}
		if in.Name != nil {
			var prevID []byte
			if existing != nil {
				prevID = existing.ValueNameID
			}
			nameID, ch, err := namevalues.PutTx(tx, prevID, *in.Name)
			if err != nil {
				return resolvedValue{}, err
			}
			resolved := resolvedValue{NameID: nameID}
			if ch != nil {
				resolved.ValueChanges = []rowchange.Change{*ch}
			}
			return resolved, nil
		}
		if len(in.ValueNameID) != 16 {
			return resolvedValue{}, ErrInvalid
		}
		return resolvedValue{NameID: in.ValueNameID}, nil
	case propertymeta.ValueTypeSubject:
		if len(in.ValueSubjectID) != 16 || hasOtherScalars(in, "subject") {
			return resolvedValue{}, ErrInvalid
		}
		return resolvedValue{SubjectID: in.ValueSubjectID}, nil
	case propertymeta.ValueTypeTerm:
		if len(in.ValueTermID) != 16 || hasOtherScalars(in, "term") {
			return resolvedValue{}, ErrInvalid
		}
		var one int
		if err := tx.QueryRow(sqlTermOnProperty, in.ValueTermID, in.PropertyID).Scan(&one); err != nil {
			if err == sql.ErrNoRows {
				return resolvedValue{}, ErrInvalid
			}
			return resolvedValue{}, err
		}
		return resolvedValue{TermID: in.ValueTermID}, nil
	case propertymeta.ValueTypeDepiction:
		if hasOtherScalars(in, "depiction") {
			return resolvedValue{}, ErrInvalid
		}
		if in.Depiction != nil {
			return resolveDepiction(tx, citationID, in.Depiction)
		}
		// No new picture: only the Observation's own value row may be kept.
		if existing != nil && len(existing.ValueDepictionID) == 16 && bytes.Equal(in.ValueDepictionID, existing.ValueDepictionID) {
			return resolvedValue{DepictionID: append([]byte(nil), existing.ValueDepictionID...)}, nil
		}
		return resolvedValue{}, ErrInvalid
	default:
		return resolvedValue{}, ErrInvalid
	}
}

func hasOtherScalars(in Input, keep string) bool {
	if keep != "text" && in.HasText {
		return true
	}
	if keep != "integer" && in.HasInteger {
		return true
	}
	if keep != "boolean" && in.HasBoolean {
		return true
	}
	if keep != "date" && (in.Date != nil || len(in.ValueDateID) > 0) {
		return true
	}
	if keep != "name" && (in.Name != nil || len(in.ValueNameID) > 0) {
		return true
	}
	if keep != "subject" && len(in.ValueSubjectID) > 0 {
		return true
	}
	if keep != "term" && len(in.ValueTermID) > 0 {
		return true
	}
	if keep != "depiction" && (in.Depiction != nil || len(in.ValueDepictionID) > 0) {
		return true
	}
	return false
}

// CountReferencingSubject returns Observations that cite subjectID as subject or value.
func CountReferencingSubject(c *database.Catalog, subjectID []byte) (int, error) {
	db, err := c.DB()
	if err != nil {
		return 0, err
	}
	if len(subjectID) != 16 {
		return 0, ErrInvalid
	}
	var n int
	if err := db.QueryRow(sqlCountBySubjectOrValue, subjectID, subjectID).Scan(&n); err != nil {
		return 0, err
	}
	return n, nil
}

// FillListedDisplayText copies a term label, name form, subject label, or
// compact date into ValueText when the row has no text of its own. Card rows
// that only read value_text stay correct for every property value type.
func FillListedDisplayText(l *Listed) {
	if l.HasText {
		return
	}
	switch {
	case l.ValueTermLabel != "":
		l.Text = l.ValueTermLabel
	case l.ValueNameForm != "":
		l.Text = l.ValueNameForm
	case l.ValueSubjectLabel != "":
		l.Text = l.ValueSubjectLabel
	case l.Date != nil:
		l.Text = datevalue.CompactDisplay(*l.Date)
	default:
		return
	}
	if l.Text != "" {
		l.HasText = true
	}
}

func getPropertyTx(tx *sql.Tx, id []byte) (properties.Property, error) {
	var p properties.Property
	err := tx.QueryRow(sqlPropertyGet, id).Scan(
		&p.ID, &p.Key, &p.Origin, &p.Label, &p.Description, &p.ValueType,
	)
	if err == sql.ErrNoRows {
		return properties.Property{}, ErrInvalid
	}
	return p, err
}

func mapConstraint(err error) error {
	if database.IsConstraintViolation(err) {
		return ErrInvalid
	}
	return err
}
