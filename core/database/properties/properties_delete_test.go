package properties_test

import (
	"database/sql"
	"errors"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties/propertiestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes/subjecttypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab/subjectvocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

func TestDelete(t *testing.T) {
	userID := []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}

	tests := []struct {
		name string
		run  func(t *testing.T, c *database.Catalog)
	}{
		{
			name: "unused user property erases and audits",
			run: func(t *testing.T, c *database.Catalog) {
				got, err := writes.Call(c, writes.Op{Action: "create_property", UserID: userID}, func(tx *database.Tx) (properties.Property, []rowchange.Change, error) {
					return properties.Create(tx, userID, "Burial Ground", propertymeta.ValueTypeText, "", "")
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, got.ID)
					return struct {
					}{}, changes, err
				}); err != nil {
					t.Fatal(err)
				}
				if latestAction(t, c) != "delete_property" {
					t.Fatalf("action %q", latestAction(t, c))
				}
				if _, err := properties.GetByID(c, got.ID); !errors.Is(err, sql.ErrNoRows) {
					t.Fatalf("still there: %v", err)
				}
			},
		},
		{
			name: "bound only to a type still erases",
			run: func(t *testing.T, c *database.Catalog) {
				got, err := writes.Call(c, writes.Op{Action: "create_property", UserID: userID}, func(tx *database.Tx) (properties.Property, []rowchange.Change, error) {
					return properties.Create(tx, userID, "Maiden Name", propertymeta.ValueTypeText, "", "")
				})
				if err != nil {
					t.Fatal(err)
				}
				typeID, err := subjecttypestest.Upsert(c, subjecttypes.Type{
					Key: "person", Origin: vocabkey.OriginProvenencia, Label: "Person",
					RefPrefix: "PER", CandidateRefPrefix: "CPR",
				})
				if err != nil {
					t.Fatal(err)
				}
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				if _, err := db.Exec(
					`INSERT INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 0)`,
					typeID, got.ID,
				); err != nil {
					t.Fatal(err)
				}
				n, err := deleteimpact.UsedBy(c, catalogmodel.KindProperty, got.ID)
				if err != nil || n != 0 {
					t.Fatalf("usedBy want 0 got %d %v", n, err)
				}
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, got.ID)
					return struct {
					}{}, changes, err
				}); err != nil {
					t.Fatal(err)
				}
				if _, err := properties.GetByID(c, got.ID); !errors.Is(err, sql.ErrNoRows) {
					t.Fatalf("still there: %v", err)
				}
				var joins int
				if err := db.QueryRow(
					`SELECT COUNT(*) FROM subject_type_properties WHERE property_id = ?`, got.ID,
				).Scan(&joins); err != nil || joins != 0 {
					t.Fatalf("binding leftover %d %v", joins, err)
				}
			},
		},
		{
			name: "bound user property releases its binding before the delete",
			run: func(t *testing.T, c *database.Catalog) {
				if err := subjectvocabtest.Install(c); err != nil {
					t.Fatal(err)
				}
				got, err := writes.Call(c, writes.Op{Action: "create_property", UserID: userID}, func(tx *database.Tx) (properties.Property, []rowchange.Change, error) {
					return properties.Create(tx, userID, "Maiden Name", propertymeta.ValueTypeText, "", "")
				})
				if err != nil {
					t.Fatal(err)
				}
				person, err := subjecttypes.Lookup(c, "person", vocabkey.OriginProvenencia)
				if err != nil {
					t.Fatal(err)
				}
				subjectvocabtest.Assign(t, c, userID, person.ID, got.ID)
				changes, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, []rowchange.Change, error) {
					ch, err := properties.Delete(tx, userID, got.ID)
					return ch, ch, err
				})
				if err != nil {
					t.Fatal(err)
				}
				if len(changes) != 2 || changes[0].EntityType != "subject_type_property" ||
					changes[0].Action != rowchange.ActionDelete || changes[1].EntityType != "property" {
					t.Fatalf("changes %+v", changes)
				}
				if changes[0].Fields["subject_type_id"].Old == nil || changes[0].Fields["property_id"].Old == nil {
					t.Fatalf("release fields %+v", changes[0].Fields)
				}
			},
		},
		{
			name: "observation inbound is in use",
			run: func(t *testing.T, c *database.Catalog) {
				if err := subjectvocabtest.Install(c); err != nil {
					t.Fatal(err)
				}
				prop, err := writes.Call(c, writes.Op{Action: "create_property", UserID: userID}, func(tx *database.Tx) (properties.Property, []rowchange.Change, error) {
					return properties.Create(tx, userID, "Outcome", propertymeta.ValueTypeText, "", "")
				})
				if err != nil {
					t.Fatal(err)
				}
				obsID := insertObservationOn(t, c, userID, prop.ID)
				n, err := deleteimpact.UsedBy(c, catalogmodel.KindProperty, prop.ID)
				if err != nil || n != 1 {
					t.Fatalf("usedBy want 1 got %d %v", n, err)
				}
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, prop.ID)
					return struct {
					}{}, changes, err
				}); !errors.Is(err, properties.ErrInUse) {
					t.Fatalf("got %v", err)
				}
				if _, err := properties.GetByID(c, prop.ID); err != nil {
					t.Fatalf("property gone: %v", err)
				}
				db, err := c.DB()
				if err != nil {
					t.Fatal(err)
				}
				var leftover int
				if err := db.QueryRow(`SELECT COUNT(*) FROM observations WHERE id = ?`, obsID).Scan(&leftover); err != nil || leftover != 1 {
					t.Fatalf("observation leftover %d %v", leftover, err)
				}
			},
		},
		{
			name: "unused terms are in use",
			run: func(t *testing.T, c *database.Catalog) {
				id, err := propertiestest.Upsert(c, properties.Property{
					Key: "residence_status", Origin: vocabkey.OriginUser,
					Label: "Residence status", ValueType: propertymeta.ValueTypeTerm,
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, _, err := writes.Run(c, writes.Op{Action: "create_property_term", UserID: userID},
					func(tx *database.Tx) (propertyterms.Term, []rowchange.Change, error) {
						return propertyterms.Create(tx, userID, id, "Lodger", "")
					}); err != nil {
					t.Fatal(err)
				}
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, id)
					return struct {
					}{}, changes, err
				}); !errors.Is(err, properties.ErrInUse) {
					t.Fatalf("got %v", err)
				}
				if _, err := properties.GetByID(c, id); err != nil {
					t.Fatalf("property gone: %v", err)
				}
			},
		},
		{
			name: "seeded is origin locked",
			run: func(t *testing.T, c *database.Catalog) {
				id, err := propertiestest.Upsert(c, properties.Property{
					Key: "occupation", Origin: vocabkey.OriginProvenencia,
					Label: "Occupation", ValueType: propertymeta.ValueTypeText,
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, id)
					return struct {
					}{}, changes, err
				}); !errors.Is(err, properties.ErrOriginLocked) {
					t.Fatalf("got %v", err)
				}
				if _, err := properties.GetByID(c, id); err != nil {
					t.Fatalf("property gone: %v", err)
				}
			},
		},
		{
			name: "unused plugin is origin locked",
			run: func(t *testing.T, c *database.Catalog) {
				id, err := propertiestest.Upsert(c, properties.Property{
					Key: "plugin_fact", Origin: "plugin:acme",
					Label: "Plugin fact", ValueType: propertymeta.ValueTypeText,
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, id)
					return struct {
					}{}, changes, err
				}); !errors.Is(err, properties.ErrOriginLocked) {
					t.Fatalf("got %v", err)
				}
				if _, err := properties.GetByID(c, id); err != nil {
					t.Fatalf("property gone: %v", err)
				}
			},
		},
		{
			name: "missing is invalid",
			run: func(t *testing.T, c *database.Catalog) {
				missing := make([]byte, 16)
				missing[15] = 9
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, missing)
					return struct {
					}{}, changes, err
				}); !errors.Is(err, properties.ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
		{
			name: "bad id",
			run: func(t *testing.T, c *database.Catalog) {
				if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) (struct {
				}, []rowchange.Change, error) {
					changes, err := properties.Delete(tx, userID, []byte{1})
					return struct {
					}{}, changes, err
				}); !errors.Is(err, properties.ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			c, err := database.Create(t.TempDir(), "t.provenencia")
			if err != nil {
				t.Fatal(err)
			}
			defer c.Close()
			r, err := ref.Mint(ref.PrefixUser)
			if err != nil {
				t.Fatal(err)
			}
			if err := users.Upsert(c, userID, "Tester", r); err != nil {
				t.Fatal(err)
			}
			tt.run(t, c)
		})
	}
}

func latestAction(t *testing.T, c *database.Catalog) string {
	t.Helper()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	var actionType string
	if err := db.QueryRow(
		`SELECT action_type FROM audit_transactions ORDER BY revision DESC LIMIT 1`,
	).Scan(&actionType); err != nil {
		t.Fatal(err)
	}
	return actionType
}

func insertObservationOn(t *testing.T, c *database.Catalog, userID, propertyID []byte) []byte {
	t.Helper()
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book",
	})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Register"})
	})
	if err != nil {
		t.Fatal(err)
	}
	art, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Scan"})
	if err != nil {
		t.Fatal(err)
	}
	placeType, err := subjecttypes.Lookup(c, "place", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(
		`INSERT OR IGNORE INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 0)`,
		placeType.ID, propertyID,
	); err != nil {
		t.Fatal(err)
	}
	graph := evidencegraphstest.SoleGraph(t, c, src.ID).ID
	place := subjectstest.OfType(t, c, userID, graph, placeType.ID, "Leeds")
	res, err := writes.Call(c, writes.Op{Action: "create_citation_with_observations", UserID: userID}, func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
		return citations.CreateWithObservations(tx, userID, citations.CreateInput{
			GraphID:    graph,
			ArtifactID: art.ID, LocatorJSON: depictionvaluetest.Locator, Transcription: "Leeds",
		}, []observations.Input{{
			SubjectID: place.ID, PropertyID: propertyID, Scalar: propertymeta.TextScalar("Leeds"),
		}})
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(res.Observations) != 1 {
		t.Fatalf("observations %d", len(res.Observations))
	}
	return res.Observations[0].ID
}

func TestUsedByCountsObservationsNotBindings(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Tester", r); err != nil {
		t.Fatal(err)
	}
	prop, err := writes.Call(c, writes.Op{Action: "create_property", UserID: userID}, func(tx *database.Tx) (properties.Property, []rowchange.Change, error) {
		return properties.Create(tx, userID, "Custom Fact", propertymeta.ValueTypeText, "", "")
	})
	if err != nil {
		t.Fatal(err)
	}
	typeID, err := subjecttypestest.Upsert(c, subjecttypes.Type{
		Key: "person", Origin: vocabkey.OriginProvenencia, Label: "Person",
		RefPrefix: "PER", CandidateRefPrefix: "CPR",
	})
	if err != nil {
		t.Fatal(err)
	}
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(
		`INSERT INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 0)`,
		typeID, prop.ID,
	); err != nil {
		t.Fatal(err)
	}
	n, err := deleteimpact.UsedBy(c, catalogmodel.KindProperty, prop.ID)
	if err != nil || n != 0 {
		t.Fatalf("binding must not count: %d %v", n, err)
	}
	bound, err := deleteimpact.UsedByAll(c, catalogmodel.KindProperty)
	if err != nil {
		t.Fatal(err)
	}
	if got, ok := bound[database.UUIDString(prop.ID)]; !ok || got != 0 {
		t.Fatalf("UsedByAll bound-only = %d (present %v), want 0", got, ok)
	}
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	insertObservationOn(t, c, userID, prop.ID)
	n, err = deleteimpact.UsedBy(c, catalogmodel.KindProperty, prop.ID)
	if err != nil || n != 1 {
		t.Fatalf("want 1 observation got %d %v", n, err)
	}
	all, err := deleteimpact.UsedByAll(c, catalogmodel.KindProperty)
	if err != nil {
		t.Fatal(err)
	}
	if got, ok := all[database.UUIDString(prop.ID)]; !ok || got != 1 {
		t.Fatalf("UsedByAll = %d (present %v), want 1", got, ok)
	}
}

// TestUsedByCountsObservationsAndTerms pins the Used by count to the delete
// gate: Observations and terms both hold a Property, so both count, and
// UsedByAll agrees with UsedBy for every Property, a bound-only and an unused
// one included.
func TestUsedByCountsObservationsAndTerms(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Tester", r); err != nil {
		t.Fatal(err)
	}
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	propID, err := propertiestest.Upsert(c, properties.Property{
		Key: "residence_status", Origin: vocabkey.OriginUser, Label: "Residence status", ValueType: propertymeta.ValueTypeTerm,
	})
	if err != nil {
		t.Fatal(err)
	}
	usedBy := func() (int, int) {
		t.Helper()
		n, err := deleteimpact.UsedBy(c, catalogmodel.KindProperty, propID)
		if err != nil {
			t.Fatal(err)
		}
		all, err := deleteimpact.UsedByAll(c, catalogmodel.KindProperty)
		if err != nil {
			t.Fatal(err)
		}
		rows, err := properties.List(c)
		if err != nil {
			t.Fatal(err)
		}
		for _, row := range rows {
			single, err := deleteimpact.UsedBy(c, catalogmodel.KindProperty, row.ID)
			if err != nil {
				t.Fatal(err)
			}
			if got, ok := all[database.UUIDString(row.ID)]; !ok || got != single {
				t.Fatalf("%s: UsedByAll = %d (present %v), UsedBy = %d", row.Key, got, ok, single)
			}
		}
		return n, all[database.UUIDString(propID)]
	}
	var terms [][]byte
	for _, label := range []string{"Lodger", "Head"} {
		term, _, err := writes.Run(c, writes.Op{Action: "create_property_term", UserID: userID},
			func(tx *database.Tx) (propertyterms.Term, []rowchange.Change, error) {
				return propertyterms.Create(tx, userID, propID, label, "")
			})
		if err != nil {
			t.Fatal(err)
		}
		terms = append(terms, term.ID)
	}
	if n, all := usedBy(); n != 2 || all != 2 {
		t.Fatalf("two terms, no Observation: UsedBy %d, UsedByAll %d; want 2", n, all)
	}

	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Register"})
	})
	if err != nil {
		t.Fatal(err)
	}
	art, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "Scan"})
	if err != nil {
		t.Fatal(err)
	}
	personType, err := subjecttypes.Lookup(c, "person", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := dbtest.MustDB(t, c).Exec(
		`INSERT OR IGNORE INTO subject_type_properties (subject_type_id, property_id, sort_order) VALUES (?, ?, 0)`,
		personType.ID, propID); err != nil {
		t.Fatal(err)
	}
	graph := evidencegraphstest.SoleGraph(t, c, src.ID).ID
	person := subjectstest.OfType(t, c, userID, graph, personType.ID, "Alice")
	var inputs []observations.Input
	for _, term := range [][]byte{terms[0], terms[1], terms[0]} {
		inputs = append(inputs, observations.Input{SubjectID: person.ID, PropertyID: propID, ValueTermID: term})
	}
	if _, err := writes.Call(c, writes.Op{Action: "create_citation_with_observations", UserID: userID}, func(tx *database.Tx) (citations.CreateResult, []rowchange.Change, error) {
		return citations.CreateWithObservations(tx, userID, citations.CreateInput{
			GraphID: graph, ArtifactID: art.ID, LocatorJSON: depictionvaluetest.Locator, Transcription: "Alice",
		}, inputs)
	}); err != nil {
		t.Fatal(err)
	}
	n, all := usedBy()
	if n != 5 || all != 5 {
		t.Fatalf("two terms and three Observations: UsedBy %d, UsedByAll %d; want 5", n, all)
	}
	tx, err := dbtest.MustDB(t, c).Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	total, err := deleteimpact.InboundTotal(tx, catalogmodel.KindProperty, propID)
	if err != nil || total != n {
		t.Fatalf("InboundTotal = %d, %v; want %d", total, err, n)
	}
}

func TestDeleteRejectsEmptyUserID(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	id := make([]byte, 16)
	id[0] = 1
	if _, err := writes.Call(c, writes.Op{Action: "delete_property", UserID: nil}, func(tx *database.Tx) (struct {
	}, []rowchange.Change, error) {
		changes, err := properties.Delete(tx, nil, id)
		return struct {
		}{}, changes, err
	}); !errors.Is(err, properties.ErrInvalid) {
		t.Fatalf("got %v", err)
	}
}
