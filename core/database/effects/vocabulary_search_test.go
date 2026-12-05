package effects_test

import (
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer/evidencelayertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote"
	"github.com/Jake-Robins-Studios/provenencia/core/database/promote/promotetest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex/searchindextest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// TestCopiedVocabularyColumnsHavePaths proves that a search document which
// copies a column of a vocabulary table is reprojected when that column is
// written, and not when another column is. A projector that copies a column of
// a vocabulary table adds a row here. Each row writes through
// writes.RunChanges, as the app does, asserts the search documents the write
// named, then that every document equals a rebuild's. The rows share one
// fixture and run in order.
func TestCopiedVocabularyColumnsHavePaths(t *testing.T) {
	r := evidencelayertest.New(t)
	userID := evidencelayertest.UserID
	src, art := r.NewSource("Kilmore census")

	// A user Source type and a Source of it.
	typeID, err := sourcetypestest.Upsert(r.C, sourcetypes.Type{Key: "census", Origin: vocabkey.OriginUser, Label: "Census"})
	if err != nil {
		t.Fatal(err)
	}
	typed, _, err := writes.Run(r.C, writes.Op{Action: "create_source", UserID: userID},
		func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
			return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Census 1851"})
		})
	if err != nil {
		t.Fatal(err)
	}

	// A user field and a Source's value of it.
	var field metadatafields.Field
	r.Run("create_metadata_field", func(tx *database.Tx) ([]rowchange.Change, error) {
		f, ch, err := metadatafields.Create(tx, "Parish", "text", "", "")
		field = f
		return ch, err
	})
	r.Run("set_source_metadata", func(tx *database.Tx) ([]rowchange.Change, error) {
		_, ch, err := sourcemetadata.Set(tx, userID, sourcemetadata.Owner{Level: vocabkey.LevelSource, ID: src.ID},
			sourcemetadata.Input{FieldID: field.ID, ValueText: "Kilmore"})
		return ch, err
	})

	// A user event type on a promoted Event, a user organization type on a
	// promoted Organization.
	newTerm := func(propKey, label string) propertyterms.Term {
		var term propertyterms.Term
		propID := r.Prop(propKey).ID // a read, so outside the write
		r.Run("create_property_term", func(tx *database.Tx) ([]rowchange.Change, error) {
			v, ch, err := propertyterms.Create(tx, userID, propID, label, "")
			term = v
			return ch, err
		})
		return term
	}
	wedding := newTerm("event_type", "wedding")
	lodge := newTerm("organization_type", "lodge")
	ev := r.Bare(src, "event")
	r.Cite(art, ev, observations.Input{PropertyID: r.Prop("event_type").ID, ValueTermID: wedding.ID})
	org := r.Bare(src, "organization")
	r.Cite(art, org,
		observations.Input{PropertyID: r.Prop("organization_name").ID, Scalar: propertymeta.TextScalar("Kilmore Lodge")},
		observations.Input{PropertyID: r.Prop("organization_type").ID, ValueTermID: lodge.ID})
	evHandle := promotetest.Save(t, r.C, userID, promote.Input{SubjectID: ev.ID}).Entity.ID
	orgHandle := promotetest.Save(t, r.C, userID, promote.Input{SubjectID: org.ID}).Entity.ID

	type docs = map[catalogmodel.Kind][][]byte
	for _, tc := range []struct {
		name  string
		write func(tx *database.Tx) ([]rowchange.Change, error)
		want  docs
		check func(t *testing.T)
	}{
		{name: "a Source type's format reprojects no document",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := sourcetypestest.SetFormatsTx(tx, typeID, sourcetypes.Formats{Full: "{source.title}"})
				return ch, err
			}},
		{name: "a Source type's label reaches the type and its Sources",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := sourcetypes.Update(tx, typeID, "Census returns", "", "")
				return ch, err
			},
			want: docs{catalogmodel.KindSourceType: {typeID}, catalogmodel.KindSource: {typed.ID}}},
		{name: "a Source type's icon reaches the type and its Sources",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := sourcetypes.Update(tx, typeID, "Census returns", "", "type_book")
				return ch, err
			},
			want: docs{catalogmodel.KindSourceType: {typeID}, catalogmodel.KindSource: {typed.ID}}},
		{name: "a Source type's description reaches only the type",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := sourcetypes.Update(tx, typeID, "Census returns", "Decennial", "type_book")
				return ch, err
			},
			want: docs{catalogmodel.KindSourceType: {typeID}}},
		{name: "an upsert of only new formats reprojects no document",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := sourcetypes.UpsertTx(tx, sourcetypes.Type{
					Key: "census", Origin: vocabkey.OriginUser, Label: "Census returns", Description: "Decennial", IconKey: "type_book",
				}, &sourcetypes.Formats{Full: "{source.title}!"})
				return ch, err
			}},
		{name: "an upsert's label reaches the type and its Sources",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := sourcetypes.UpsertTx(tx, sourcetypes.Type{
					Key: "census", Origin: vocabkey.OriginUser, Label: "Census schedule", Description: "Decennial", IconKey: "type_book",
				}, nil)
				return ch, err
			},
			want: docs{catalogmodel.KindSourceType: {typeID}, catalogmodel.KindSource: {typed.ID}}},
		{name: "a field's label reaches the Sources that hold it",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := metadatafields.Update(tx, field.ID, "Township", "text", "", "")
				return ch, err
			},
			want: docs{catalogmodel.KindMetadataField: {field.ID}, catalogmodel.KindSource: {src.ID}},
			check: func(t *testing.T) {
				_, _, body := docText(t, r.C, "source", src.ID)
				if !strings.Contains(body, "metadata:\tTownship: Kilmore") || strings.Contains(body, "Parish") {
					t.Errorf("Source body %q, want Township and no Parish", body)
				}
			}},
		{name: "a field's description reaches no Source",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := metadatafields.Update(tx, field.ID, "Township", "text", "Where it was recorded", "")
				return ch, err
			},
			want: docs{catalogmodel.KindMetadataField: {field.ID}}},
		{name: "a field's unknown text reaches no Source",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := metadatafields.Update(tx, field.ID, "Township", "text", "Where it was recorded", "illegible")
				return ch, err
			},
			want: docs{catalogmodel.KindMetadataField: {field.ID}}},
		{name: "an event type's label reaches the Events of it",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := propertyterms.Update(tx, userID, wedding.ID, "handfasting", "")
				return ch, err
			},
			want: docs{catalogmodel.KindCanonicalEntity: {evHandle}},
			check: func(t *testing.T) {
				title, _, _ := docText(t, r.C, "event", evHandle)
				if title != "Unspecified handfasting" {
					t.Errorf("Event title %q, want Unspecified handfasting", title)
				}
			}},
		{name: "an organization type's label reaches the Organizations of it",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := propertyterms.Update(tx, userID, lodge.ID, "guild", "")
				return ch, err
			},
			want: docs{catalogmodel.KindCanonicalEntity: {orgHandle}},
			check: func(t *testing.T) {
				_, secondary, _ := docText(t, r.C, "organization", orgHandle)
				if !strings.Contains(secondary, "~\tguild") || strings.Contains(secondary, "lodge") {
					t.Errorf("Organization secondary %q, want guild and no lodge", secondary)
				}
			}},
		{name: "a term's description reaches no handle",
			write: func(tx *database.Tx) ([]rowchange.Change, error) {
				_, ch, err := propertyterms.Update(tx, userID, wedding.ID, "handfasting", "A binding")
				return ch, err
			}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			res, err := writes.RunChanges(r.C, writes.Op{Action: "update", UserID: userID}, tc.write)
			if err != nil {
				t.Fatal(err)
			}
			got := docs{}
			for _, s := range res.Effects.Search {
				got[catalogmodel.Kind(s.Kind)] = s.IDs
			}
			if len(got) != len(tc.want) {
				t.Fatalf("search documents %x, want %x", got, tc.want)
			}
			for kind, ids := range tc.want {
				if !sameIDs(got[kind], ids) {
					t.Errorf("%s documents %x, want %x", kind, got[kind], ids)
				}
			}
			searchindextest.AssertDocsMatchRebuild(t, r.C)
			if tc.check != nil {
				tc.check(t)
			}
		})
	}

	// Every vocabulary table is one a document copies a column of, or one no
	// document reads but by an immutable key.
	copied := []string{"source_types", "source_metadata_fields", "property_terms"}
	notCopied := []string{
		"source_credibility_grades",
		"subject_types", // read only by its immutable key
		"properties",    // read only by its immutable key
		"name_format_profiles",
		"name_alias_tables",
		"project_settings",
	}
	for _, table := range catalogmodel.Tables {
		if table.Bucket == catalogmodel.BucketVocab && !slices.Contains(copied, table.Name) && !slices.Contains(notCopied, table.Name) {
			t.Errorf("vocabulary table %s is not classified: add a row above if a search document copies a column of it, else list it in notCopied", table.Name)
		}
	}
}

// docText is a search document's title, secondary and body.
func docText(t *testing.T, c *database.Catalog, kind string, id []byte) (title, secondary, body string) {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if err := db.QueryRow(`SELECT title, secondary, body FROM catalog_search_docs WHERE kind = ? AND entity_id = ?`,
		kind, database.UUIDString(id)).Scan(&title, &secondary, &body); err != nil {
		t.Fatalf("%s %x document: %v", kind, id, err)
	}
	return title, secondary, body
}
