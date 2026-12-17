package deleteimpact

import (
	"database/sql"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
)

const listedSnippetMaxRunes = 80

func projectListed(tx *sql.Tx, kind catalogmodel.Kind, row probeRow) (Listed, error) {
	out := Listed{ID: row.ID, Ref: row.Ref}
	var (
		title string
		loc   workspacelocation.Location
		err   error
	)
	if kind == catalogmodel.KindCanonicalEntity {
		title, loc, out.PrimaryKind, err = projectCanonicalEntity(tx, row.ID, row.Ref)
	} else {
		title, loc, err = projectKind(tx, kind, row)
	}
	if err != nil {
		return Listed{}, err
	}
	out.Title = title
	out.Location = loc
	if out.Location.Ref == "" {
		out.Location.Ref = row.Ref
	}
	// A graph location names the Source in SourceTitle alone; its listed title is the row's.
	if out.Location.Title == "" && out.Location.GraphID == "" {
		out.Location.Title = title
	}
	return out, nil
}

func projectKind(tx *sql.Tx, kind catalogmodel.Kind, row probeRow) (string, workspacelocation.Location, error) {
	switch kind {
	case catalogmodel.KindObservation:
		return projectObservation(tx, row.ID, row.Ref)
	case catalogmodel.KindSubject:
		return projectSubject(tx, row.ID, row.Ref)
	case catalogmodel.KindCitation:
		return projectCitation(tx, row.ID, row.Ref)
	case catalogmodel.KindArtifact:
		return projectArtifact(tx, row.ID, row.Ref)
	case catalogmodel.KindSource:
		return projectSource(tx, row.ID, row.Ref)
	case catalogmodel.KindEvidenceGraph:
		return projectEvidenceGraph(tx, row.ID, row.Ref)
	case catalogmodel.KindSourceType:
		return projectVocab(tx, `SELECT label FROM source_types WHERE id = ?`, row.ID, row.Ref, workspacelocation.Location{
			Section: workspacelocation.SourceTypes, TypeID: database.UUIDString(row.ID),
		})
	case catalogmodel.KindMetadataField:
		return projectVocab(tx, `SELECT label FROM source_metadata_fields WHERE id = ?`, row.ID, row.Ref, workspacelocation.Location{
			Section: workspacelocation.Metadata, FieldID: database.UUIDString(row.ID),
		})
	case catalogmodel.KindProperty:
		return projectVocab(tx, `SELECT label FROM properties WHERE id = ?`, row.ID, row.Ref, workspacelocation.Location{
			Section: workspacelocation.Properties, PropertyID: database.UUIDString(row.ID),
		})
	case catalogmodel.KindPropertyTerm:
		return projectPropertyTerm(tx, row.ID, row.Ref)
	case catalogmodel.KindSubjectType:
		return projectSubjectType(tx, row.ID, row.Ref)
	case catalogmodel.KindCredibilityGrade:
		return projectVocab(tx, `SELECT label FROM source_credibility_grades WHERE id = ?`, row.ID, row.Ref, workspacelocation.Location{
			Section: workspacelocation.Sources,
		})
	case catalogmodel.KindCanonicalEntity:
		title, loc, _, err := projectCanonicalEntity(tx, row.ID, row.Ref)
		return title, loc, err
	default:
		return row.Ref, workspacelocation.Location{Ref: row.Ref, Title: row.Ref}, nil
	}
}

func projectObservation(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var propLabel, value sql.NullString
	var subIDB []byte
	err := tx.QueryRow(`
		SELECT p.label,
			COALESCE(NULLIF(pt.label, ''), NULLIF(o.value_text, ''), nv.form, vs.label,
				CASE WHEN o.value_integer IS NOT NULL THEN CAST(o.value_integer AS TEXT) END,
				NULLIF(TRIM(dv.phrase), ''),
				CASE WHEN dv.start_year IS NOT NULL THEN CAST(dv.start_year AS TEXT) END,
				''),
			o.subject_id
		FROM observations o
		JOIN properties p ON p.id = o.property_id
		LEFT JOIN property_terms pt ON pt.id = o.value_term_id
		LEFT JOIN name_values nv ON nv.id = o.value_name_id
		LEFT JOIN subjects vs ON vs.id = o.value_subject_id
		LEFT JOIN date_values dv ON dv.id = o.value_date_id
		WHERE o.id = ?`, id,
	).Scan(&propLabel, &value, &subIDB)
	if err == sql.ErrNoRows {
		return ref, workspacelocation.Location{Section: workspacelocation.Sources, SourceSurface: workspacelocation.SurfaceGraph, Ref: ref}, nil
	}
	if err != nil {
		return "", workspacelocation.Location{}, err
	}
	_, loc, err := projectSubject(tx, subIDB, ref)
	if err != nil {
		return "", workspacelocation.Location{}, err
	}
	title := propLabel.String
	if v := strings.TrimSpace(value.String); v != "" {
		title = propLabel.String + ": " + v
	}
	if title == "" {
		title = ref
	}
	return title, loc, nil
}

// projectSubject lists the Subject by its label and opens its graph's canvas
// with the Subject selected. The location is a graph location, so it names
// the Source (workspacelocation.Graph).
func projectSubject(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var label, srcRef, srcTitle sql.NullString
	var srcID, graphID []byte
	err := tx.QueryRow(`
		SELECT sub.label, sub.source_id, sub.graph_id, src.ref, src.title
		FROM subjects sub
		JOIN sources src ON src.id = sub.source_id
		WHERE sub.id = ?`, id,
	).Scan(&label, &srcID, &graphID, &srcRef, &srcTitle)
	if err == sql.ErrNoRows {
		return ref, workspacelocation.Location{Section: workspacelocation.Sources, SourceSurface: workspacelocation.SurfaceGraph, SubjectID: database.UUIDString(id), Ref: ref}, nil
	}
	if err != nil {
		return "", workspacelocation.Location{}, err
	}
	loc := workspacelocation.Graph(database.UUIDString(srcID), database.UUIDString(graphID), srcRef.String, srcTitle.String)
	loc.SubjectID = database.UUIDString(id)
	return titleOrRef(label.String, ref), loc, nil
}

// projectCitation lists the Citation by its transcription and opens it in its
// graph's composer, a page of the graph. The location names the Source
// (workspacelocation.Graph), the Citation and its Artifact; it names no Subject.
// The first Observation's Subject names the listed row only when the Citation has
// no transcription.
func projectCitation(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var srcID, artID, graphID []byte
	var srcRef, srcTitle, transcription sql.NullString
	err := tx.QueryRow(`
		SELECT a.source_id, c.artifact_id, c.graph_id, src.ref, src.title, c.transcription
		FROM citations c
		JOIN artifacts a ON a.id = c.artifact_id
		JOIN sources src ON src.id = a.source_id
		WHERE c.id = ?`, id,
	).Scan(&srcID, &artID, &graphID, &srcRef, &srcTitle, &transcription)
	if err == sql.ErrNoRows {
		return "", workspacelocation.Location{Section: workspacelocation.Sources, SourceSurface: workspacelocation.SurfaceCitationComposer, CitationID: database.UUIDString(id), Ref: ref, Title: ref}, nil
	}
	if err != nil {
		return "", workspacelocation.Location{}, err
	}
	var subLabel, subRef sql.NullString
	obsErr := tx.QueryRow(`
		SELECT sub.label, sub.ref
		FROM observations o
		JOIN subjects sub ON sub.id = o.subject_id
		WHERE o.citation_id = ?
		ORDER BY o.ref COLLATE NOCASE
		LIMIT 1`, id,
	).Scan(&subLabel, &subRef)
	if obsErr != nil && obsErr != sql.ErrNoRows {
		return "", workspacelocation.Location{}, obsErr
	}
	title := listedSnippet(transcription.String, listedSnippetMaxRunes)
	if title == "" {
		title = titleOrRef(subLabel.String, ref)
	}
	loc := workspacelocation.Graph(database.UUIDString(srcID), database.UUIDString(graphID), srcRef.String, srcTitle.String)
	loc.SourceSurface = workspacelocation.SurfaceCitationComposer
	loc.CitationID = database.UUIDString(id)
	loc.ArtifactID = database.UUIDString(artID)
	return title, loc, nil
}

func listedSnippet(s string, maxRunes int) string {
	s = strings.Join(strings.Fields(s), " ")
	if s == "" || maxRunes <= 0 {
		return ""
	}
	out, cut := valuecompare.FirstLetters(s, maxRunes)
	if cut {
		out += "…"
	}
	return out
}

func projectArtifact(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var label sql.NullString
	var srcID []byte
	err := tx.QueryRow(`SELECT label, source_id FROM artifacts WHERE id = ?`, id).Scan(&label, &srcID)
	if err == sql.ErrNoRows {
		return ref, workspacelocation.Location{Section: workspacelocation.Sources, SourceSurface: workspacelocation.SurfacePage, ArtifactID: database.UUIDString(id), Ref: ref}, nil
	}
	if err != nil {
		return "", workspacelocation.Location{}, err
	}
	title := titleOrRef(label.String, ref)
	return title, workspacelocation.Location{
		Section:       workspacelocation.Sources,
		SourceID:      database.UUIDString(srcID),
		ArtifactID:    database.UUIDString(id),
		SourceSurface: workspacelocation.SurfacePage,
		Ref:           ref,
		Title:         title,
	}, nil
}

func projectSource(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var title sql.NullString
	err := tx.QueryRow(`SELECT title FROM sources WHERE id = ?`, id).Scan(&title)
	if err == sql.ErrNoRows {
		return ref, workspacelocation.Location{Section: workspacelocation.Sources, SourceSurface: workspacelocation.SurfacePage, SourceID: database.UUIDString(id), Ref: ref}, nil
	}
	if err != nil {
		return "", workspacelocation.Location{}, err
	}
	label := titleOrRef(title.String, ref)
	return label, workspacelocation.Location{
		Section:       workspacelocation.Sources,
		SourceID:      database.UUIDString(id),
		SourceSurface: workspacelocation.SurfacePage,
		Ref:           ref,
		Title:         label,
	}, nil
}

// projectEvidenceGraph lists the graph by its name and opens its canvas. The
// location names the Source (workspacelocation.Graph).
func projectEvidenceGraph(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var name string
	var srcRef, srcTitle sql.NullString
	var sourceID []byte
	err := tx.QueryRow(`
		SELECT g.name, g.source_id, src.ref, src.title
		FROM evidence_graphs g
		JOIN sources src ON src.id = g.source_id
		WHERE g.id = ?`, id,
	).Scan(&name, &sourceID, &srcRef, &srcTitle)
	if err == sql.ErrNoRows {
		return ref, workspacelocation.Location{Section: workspacelocation.Sources, SourceSurface: workspacelocation.SurfacePage, Ref: ref}, nil
	}
	if err != nil {
		return "", workspacelocation.Location{}, err
	}
	return titleOrRef(name, ref), workspacelocation.Graph(database.UUIDString(sourceID), database.UUIDString(id), srcRef.String, srcTitle.String), nil
}

// projectPropertyTerm deep-links a term to its parent property's Properties inspector row.
func projectPropertyTerm(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var label sql.NullString
	var propID []byte
	err := tx.QueryRow(`SELECT label, property_id FROM property_terms WHERE id = ?`, id).Scan(&label, &propID)
	if err != nil && err != sql.ErrNoRows {
		return "", workspacelocation.Location{}, err
	}
	return titleOrRef(label.String, ref), workspacelocation.Location{
		Section:    workspacelocation.Properties,
		PropertyID: database.UUIDString(propID),
		Ref:        ref,
		Title:      titleOrRef(label.String, ref),
	}, nil
}

// projectSubjectType deep-links a type to its Properties type-strip category.
func projectSubjectType(tx *sql.Tx, id []byte, ref string) (string, workspacelocation.Location, error) {
	var label, key sql.NullString
	err := tx.QueryRow(`SELECT label, key FROM subject_types WHERE id = ?`, id).Scan(&label, &key)
	if err != nil && err != sql.ErrNoRows {
		return "", workspacelocation.Location{}, err
	}
	return titleOrRef(label.String, ref), workspacelocation.Location{
		Section:        workspacelocation.Properties,
		SubjectTypeKey: key.String,
		Ref:            ref,
		Title:          titleOrRef(label.String, ref),
	}, nil
}

func titleOrRef(label, ref string) string {
	if title := strings.TrimSpace(label); title != "" {
		return title
	}
	return ref
}

// projectCanonicalEntity titles a handle by the one rule: its label when it has
// one, else its ref. primaryKind is its type key when the handle is of a primary
// kind, "" otherwise (and when the handle is gone).
func projectCanonicalEntity(tx *sql.Tx, id []byte, ref string) (title string, loc workspacelocation.Location, primaryKind string, err error) {
	var label sql.NullString
	var key, origin string
	err = tx.QueryRow(`
		SELECT e.ref, e.label, st.key, st.origin
		FROM canonical_entities e
		JOIN subject_types st ON st.id = e.subject_type_id
		WHERE e.id = ?`, id).Scan(&ref, &label, &key, &origin)
	if err == sql.ErrNoRows {
		return ref, workspacelocation.Location{Section: workspacelocation.Persons, Ref: ref}, "", nil
	}
	if err != nil {
		return "", workspacelocation.Location{}, "", err
	}
	title = ref
	if conclusiontitle.Choose(false, label.String) == conclusiontitle.SourceLabel {
		title = conclusiontitle.Label(label.String)
	}
	if vocabkey.IsPrimaryType(key, origin) {
		primaryKind = key
		if loc, ok := workspacelocation.Conclusion(key, database.UUIDString(id), ref, title); ok {
			return title, loc, primaryKind, nil
		}
	}
	return title, workspacelocation.Location{Section: workspacelocation.Sources, Ref: ref, Title: title}, primaryKind, nil
}

func projectVocab(tx *sql.Tx, q string, id []byte, ref string, loc workspacelocation.Location) (string, workspacelocation.Location, error) {
	var label sql.NullString
	err := tx.QueryRow(q, id).Scan(&label)
	if err != nil && err != sql.ErrNoRows {
		return "", workspacelocation.Location{}, err
	}
	title := titleOrRef(label.String, ref)
	loc.Ref = ref
	loc.Title = title
	return title, loc, nil
}
