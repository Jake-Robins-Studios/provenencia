package deleteimpact_test

import (
	"bytes"
	"maps"
	"reflect"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations/citationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields/metadatafieldstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations/observationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties/propertiestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibility"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibilitygrades"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibilitygrades/sourcecredibilitygradestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcemetadata"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes/subjecttypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab/subjectvocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

// removal is what a case hands the guard test once its row exists: the delete
// of the row's parent, which of the entity's changes is the row's when the
// parent holds several of one entity (nil: any), and the changes that created
// the row when the latest revision is not them (nil: the latest revision).
type removal struct {
	remove  func(t *testing.T)
	row     func(rowchange.Change) bool
	created []rowchange.Change
}

// auditedTables is every table the guard test holds: the table of each audited
// foreign key, and the tables deleteimpact removes whole or owns.
func auditedTables() []string {
	set := map[string]bool{"observations": true, "canonical_entities": true, "date_values": true, "depiction_values": true}
	for _, fk := range catalogmodel.FKs {
		if fk.Audited {
			set[fk.From] = true
		}
	}
	return slices.Sorted(maps.Keys(set))
}

// TestFacetDeleteMatchesCreate makes a row of every audited table through its
// writer, deletes its parent, and holds the two audit changes to each other and
// to the table's columns: storedrow records the create, the update and the
// delete from the stored row, so a column added to a table reaches all of them
// or fails here. A table with no case fails too.
func TestFacetDeleteMatchesCreate(t *testing.T) {
	cases := map[string]func(t *testing.T, c *database.Catalog, userID []byte) removal{
		"source_notes": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			src := bareSource(t, c, userID)
			if _, _, err := writes.Run(c, writes.Op{Action: "create_source_note", UserID: userID}, func(tx *database.Tx) (sources.Note, []rowchange.Change, error) {
				return sources.AddNote(tx, userID, src.ID, "Faded ink")
			}); err != nil {
				t.Fatal(err)
			}
			return removal{remove: removeSource(c, userID, src.ID)}
		},
		"source_credibility_assessments": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			src := bareSource(t, c, userID)
			if err := sourcecredibilitygradestest.Install(c); err != nil {
				t.Fatal(err)
			}
			grade, err := sourcecredibilitygrades.Lookup(c, "standard", vocabkey.OriginProvenencia)
			if err != nil {
				t.Fatal(err)
			}
			// An assessment with no argument still records the column (AC-1.4).
			if _, _, err := writes.Run(c, writes.Op{Action: "create_source_credibility_assessment", UserID: userID}, func(tx *database.Tx) (sourcecredibility.Assessment, []rowchange.Change, error) {
				return sourcecredibility.Upsert(tx, userID, sourcecredibility.UpsertInput{SourceID: src.ID, CredibilityGradeID: grade.ID, Argument: ""})
			}); err != nil {
				t.Fatal(err)
			}
			return removal{remove: removeSource(c, userID, src.ID)}
		},
		"source_metadata":                metadataCase(sourceOwner),
		"source_metadata_layout":         metadataCase(sourceOwner),
		"artifact_metadata":              metadataCase(artifactOwner),
		"artifact_metadata_layout":       metadataCase(artifactOwner),
		"evidence_graph_metadata":        metadataCase(secondGraphOwner),
		"evidence_graph_metadata_layout": metadataCase(secondGraphOwner),
		"citation_metadata":              metadataCase(citationOf),
		"citation_metadata_layout":       metadataCase(citationOf),
		"identity_claims": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			james, entity := claimFixture(t, c, userID)
			mustClaim(t, c, userID, james, entity)
			return removal{remove: removeSubject(c, userID, james.ID)}
		},
		"canonical_entities": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			james, entity := claimFixture(t, c, userID)
			_, created := dbtest.LatestRevision(t, dbtest.MustDB(t, c))
			mustClaim(t, c, userID, james, entity)
			return removal{remove: removeSubject(c, userID, james.ID), created: created}
		},
		"date_values": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			src := bareSource(t, c, userID)
			if _, _, err := writes.Run(c, writes.Op{Action: "set_source_date", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
				return sources.SetDate(tx, userID, src.ID, datevaluetest.YMD(1880, 0, 0), valuemark.Mark{})
			}); err != nil {
				t.Fatal(err)
			}
			return removal{remove: removeSource(c, userID, src.ID)}
		},
		"depiction_values": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			if err := subjectvocabtest.Install(c); err != nil {
				t.Fatal(err)
			}
			src, _, graph := ownerFixture(t, c, userID, "Register")
			person, err := subjecttypes.Lookup(c, "person", vocabkey.OriginProvenencia)
			if err != nil {
				t.Fatal(err)
			}
			likeness, err := properties.Lookup(c, "likeness", vocabkey.OriginProvenencia)
			if err != nil {
				t.Fatal(err)
			}
			subject := subjectstest.OfType(t, c, userID, graph.ID, person.ID, "James")
			file := observationstest.FileArtifact(t, c, userID, src.ID)
			res, _, err := observationstest.SaveCitation(c, userID, graph.ID, file, observations.Input{
				SubjectID: subject.ID, PropertyID: likeness.ID,
				Depiction: &observations.DepictionInput{RegionJSON: observationstest.LikenessRegion, ImagePath: observationstest.Crop(t, 300, 200, 128)},
			})
			if err != nil {
				t.Fatal(err)
			}
			return removal{remove: removeObservation(c, userID, res.Observations[0].ID)}
		},
		"evidence_graphs": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			_, art, _ := ownerFixture(t, c, userID, "Register")
			src := sourceOf(t, c, art.ID)
			g := evidencegraphstest.Create(t, c, userID, src, "Second", art.ID)
			return removal{remove: removeGraph(c, userID, g.ID)}
		},
		"evidence_graph_artifacts": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			src, art, _ := ownerFixture(t, c, userID, "Register")
			// B is linked to the default graph only; the second graph holds A.
			b, err := artifactstest.Create(c, userID, artifacts.CreateInput{SourceID: src.ID, Label: "B"})
			if err != nil {
				t.Fatal(err)
			}
			g := evidencegraphstest.Create(t, c, userID, src.ID, "Second", art.ID)
			if _, err := writes.RunChanges(c, writes.Op{Action: "link_artifact", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				return evidencegraphs.Link(tx, userID, g.ID, b.ID)
			}); err != nil {
				t.Fatal(err)
			}
			return removal{remove: removeGraph(c, userID, g.ID), row: linksArtifact(b.ID)}
		},
		"citations": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			cit := notedCitation(t, c, userID)
			return removal{remove: removeCitation(c, userID, cit.ID)}
		},
		"citation_notes": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			cit := notedCitation(t, c, userID)
			return removal{remove: removeCitation(c, userID, cit.ID)}
		},
		"observations": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			obs := notedObservation(t, c, userID)
			return removal{remove: removeObservation(c, userID, obs.ID)}
		},
		"observation_notes": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			obs := notedObservation(t, c, userID)
			return removal{remove: removeObservation(c, userID, obs.ID)}
		},
		"subject_type_properties": func(t *testing.T, c *database.Catalog, userID []byte) removal {
			typeID, err := subjecttypestest.Upsert(c, subjecttypes.Type{
				Key: "ledger", Origin: vocabkey.OriginProvenencia, Label: "Ledger", RefPrefix: "LDG", CandidateRefPrefix: "LDC",
			})
			if err != nil {
				t.Fatal(err)
			}
			propID, err := propertiestest.Upsert(c, properties.Property{
				Key: "folio", Origin: vocabkey.OriginUser, Label: "Folio", ValueType: propertymeta.ValueTypeText,
			})
			if err != nil {
				t.Fatal(err)
			}
			if _, err := writes.RunChanges(c, writes.Op{Action: "append_subject_type_property", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
				return subjectvocab.AppendBinding(tx, userID, typeID, propID)
			}); err != nil {
				t.Fatal(err)
			}
			return removal{remove: func(t *testing.T) {
				t.Helper()
				if _, err := writes.RunChanges(c, writes.Op{Action: "delete_property", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
					return properties.Delete(tx, userID, propID)
				}); err != nil {
					t.Fatal(err)
				}
			}}
		},
	}

	// check makes the row of table with build, removes its parent, and holds the
	// create and delete changes to each other and to wantColumns.
	check := func(t *testing.T, table string, build func(t *testing.T, c *database.Catalog, userID []byte) removal, alter string, wantColumns ...string) {
		entity, ok := effects.EntityOf(table)
		if !ok {
			t.Fatalf("%s has no effects entity", table)
		}
		c, userID := testCatalog(t)
		db := dbtest.MustDB(t, c)
		if alter != "" {
			if _, err := db.Exec(alter); err != nil {
				t.Fatal(err)
			}
		}
		rm := build(t, c, userID)
		rowOf := rm.row
		if rowOf == nil {
			rowOf = func(rowchange.Change) bool { return true }
		}

		made := rm.created
		if made == nil {
			_, made = dbtest.LatestRevision(t, db)
		}
		created := only(t, made, entity, rowchange.ActionCreate, rowOf, nil)
		rm.remove(t)
		_, gone := dbtest.LatestRevision(t, db)
		deleted := only(t, gone, entity, rowchange.ActionDelete, rowOf, created.EntityID)

		columns := tableColumns(t, db, table)
		for _, extra := range wantColumns {
			if !slices.Contains(columns, extra) {
				t.Fatalf("%s has no column %s", table, extra)
			}
		}
		if got := fieldKeys(created); !slices.Equal(got, columns) {
			t.Errorf("create keys %v, table columns %v", got, columns)
		}
		if got := fieldKeys(deleted); !slices.Equal(got, columns) {
			t.Errorf("delete keys %v, table columns %v", got, columns)
		}
		for k, diff := range created.Fields {
			if got := deleted.Fields[k].Old; !reflect.DeepEqual(got, diff.New) {
				t.Errorf("%s: created as %#v, deleted as %#v", k, diff.New, got)
			}
		}
	}

	for _, table := range auditedTables() {
		t.Run(table, func(t *testing.T) {
			build, ok := cases[table]
			if !ok {
				t.Fatalf("%s is audited and has no case here", table)
			}
			check(t, table, build, "")
		})
	}
	// A column added to a table reaches the create and the delete with no list
	// to edit (AC-1.2).
	t.Run("source_notes_added_column", func(t *testing.T) {
		check(t, "source_notes", cases["source_notes"], `ALTER TABLE source_notes ADD COLUMN extra TEXT`, "extra")
	})
}

// only is the one change of the entity and action in a revision that rowOf
// accepts, and has id when id is given; none or several fail the test.
func only(t *testing.T, revision []rowchange.Change, entity, action string, rowOf func(rowchange.Change) bool, id []byte) rowchange.Change {
	t.Helper()
	var found []rowchange.Change
	for _, ch := range revision {
		if ch.EntityType == entity && ch.Action == action && rowOf(ch) && (id == nil || bytes.Equal(ch.EntityID, id)) {
			found = append(found, ch)
		}
	}
	if len(found) != 1 {
		t.Fatalf("%d %s changes of %s in %v, want 1", len(found), action, entity, dbtest.EntityTypes(revision))
	}
	return found[0]
}

// linksArtifact accepts the change of the link to one Artifact. A create holds
// the id in new, a delete in old.
func linksArtifact(artifactID []byte) func(rowchange.Change) bool {
	want := database.UUIDString(artifactID)
	return func(ch rowchange.Change) bool {
		d := ch.Fields["artifact_id"]
		return d.New == want || d.Old == want
	}
}

func fieldKeys(ch rowchange.Change) []string {
	keys := make([]string, 0, len(ch.Fields))
	for k := range ch.Fields {
		keys = append(keys, k)
	}
	slices.Sort(keys)
	return keys
}

func tableColumns(t *testing.T, db database.Querier, table string) []string {
	t.Helper()
	rows, err := db.Query(`SELECT name FROM pragma_table_info(?)`, table)
	if err != nil {
		t.Fatal(err)
	}
	defer rows.Close()
	var out []string
	for rows.Next() {
		var name string
		if err := rows.Scan(&name); err != nil {
			t.Fatal(err)
		}
		out = append(out, name)
	}
	if err := rows.Err(); err != nil {
		t.Fatal(err)
	}
	slices.Sort(out)
	return out
}

// bareSource is a Source of a book type with no Artifact.
func bareSource(t *testing.T, c *database.Catalog, userID []byte) sources.Source {
	t.Helper()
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
	return src
}

func sourceOf(t *testing.T, c *database.Catalog, artifactID []byte) []byte {
	t.Helper()
	a, err := artifacts.Get(c, artifactID)
	if err != nil {
		t.Fatal(err)
	}
	return a.SourceID
}

func removeSource(c *database.Catalog, userID, id []byte) func(*testing.T) {
	return runDelete(c, userID, "delete_source", func(tx *database.Tx) ([]rowchange.Change, error) {
		return sources.Delete(tx, userID, id)
	})
}

func removeSubject(c *database.Catalog, userID, id []byte) func(*testing.T) {
	return runDelete(c, userID, "delete_subject", func(tx *database.Tx) ([]rowchange.Change, error) {
		return subjects.Delete(tx, userID, id)
	})
}

// claimFixture is a person Subject on a Source and a handle of its type, not yet
// joined by a claim.
func claimFixture(t *testing.T, c *database.Catalog, userID []byte) (subjects.Subject, canonicalentities.Entity) {
	t.Helper()
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	person, err := subjecttypes.Lookup(c, "person", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	src := mustSource(t, c, userID)
	james := mustSubject(t, c, userID, src.ID, person.ID, "James")
	return james, mustEntity(t, c, userID, person.ID)
}

func removeGraph(c *database.Catalog, userID, id []byte) func(*testing.T) {
	return runDelete(c, userID, "delete_evidence_graph", func(tx *database.Tx) ([]rowchange.Change, error) {
		return evidencegraphs.Delete(tx, userID, id)
	})
}

func removeCitation(c *database.Catalog, userID, id []byte) func(*testing.T) {
	return runDelete(c, userID, "delete_citation", func(tx *database.Tx) ([]rowchange.Change, error) {
		return citations.Delete(tx, userID, id)
	})
}

func removeObservation(c *database.Catalog, userID, id []byte) func(*testing.T) {
	return runDelete(c, userID, "delete_observation", func(tx *database.Tx) ([]rowchange.Change, error) {
		return observations.Delete(tx, userID, id)
	})
}

func runDelete(c *database.Catalog, userID []byte, action string, do func(*database.Tx) ([]rowchange.Change, error)) func(*testing.T) {
	return func(t *testing.T) {
		t.Helper()
		if _, err := writes.RunChanges(c, writes.Op{Action: action, UserID: userID}, do); err != nil {
			t.Fatal(err)
		}
	}
}

// metadataCase sets one value on the owner a builder makes, which creates its
// value row and its layout row, and deletes the owner's parent.
func metadataCase(build func(t *testing.T, c *database.Catalog, userID []byte) (sourcemetadata.Owner, func(*testing.T))) func(t *testing.T, c *database.Catalog, userID []byte) removal {
	return func(t *testing.T, c *database.Catalog, userID []byte) removal {
		owner, remove := build(t, c, userID)
		fieldID, err := metadatafieldstest.Upsert(c, metadatafields.Field{Key: "shelfmark", Origin: vocabkey.OriginUser, Label: "Shelfmark", DataType: "text"})
		if err != nil {
			t.Fatal(err)
		}
		runOwnerSet(t, c, userID, owner, fieldID, "14")
		return removal{remove: remove}
	}
}

func sourceOwner(t *testing.T, c *database.Catalog, userID []byte) (sourcemetadata.Owner, func(*testing.T)) {
	src := bareSource(t, c, userID)
	return sourcemetadata.Owner{Level: vocabkey.LevelSource, ID: src.ID}, removeSource(c, userID, src.ID)
}

func artifactOwner(t *testing.T, c *database.Catalog, userID []byte) (sourcemetadata.Owner, func(*testing.T)) {
	_, art, _ := ownerFixture(t, c, userID, "Register")
	return art, runDelete(c, userID, "delete_artifact", func(tx *database.Tx) ([]rowchange.Change, error) {
		return artifacts.Delete(tx, userID, art.ID)
	})
}

// secondGraphOwner is a second graph of a Source, which a Source's last graph
// does not block removing.
func secondGraphOwner(t *testing.T, c *database.Catalog, userID []byte) (sourcemetadata.Owner, func(*testing.T)) {
	src, art, _ := ownerFixture(t, c, userID, "Register")
	g := evidencegraphstest.Create(t, c, userID, src.ID, "Second", art.ID)
	return sourcemetadata.Owner{Level: vocabkey.LevelGraph, ID: g.ID}, removeGraph(c, userID, g.ID)
}

func citationOf(t *testing.T, c *database.Catalog, userID []byte) (sourcemetadata.Owner, func(*testing.T)) {
	_, art, graph := ownerFixture(t, c, userID, "Register")
	owner := citationOwner(t, c, userID, art, graph)
	return owner, removeCitation(c, userID, owner.ID)
}

// notedCitation is a Citation of the sole graph and its Artifact with one note.
func notedCitation(t *testing.T, c *database.Catalog, userID []byte) citations.Citation {
	t.Helper()
	_, art, graph := ownerFixture(t, c, userID, "Register")
	cit, err := citationstest.Create(c, userID, citations.CreateInput{
		ArtifactID: art.ID, GraphID: graph.ID, LocatorJSON: depictionvaluetest.Locator, Notes: []string{"Faded ink"},
	})
	if err != nil {
		t.Fatal(err)
	}
	return cit
}

// notedObservation is a place's toponym Observation with one note, cited on a
// Citation of the sole graph.
func notedObservation(t *testing.T, c *database.Catalog, userID []byte) observations.Observation {
	t.Helper()
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	_, art, graph := ownerFixture(t, c, userID, "Register")
	placeType, err := subjecttypes.Lookup(c, "place", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	toponym, err := properties.Lookup(c, "toponym", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	place := subjectstest.OfType(t, c, userID, graph.ID, placeType.ID, "Leeds")
	res, _, err := observationstest.Cite(c, userID, graph.ID, art.ID, depictionvaluetest.Locator, observations.Input{
		SubjectID: place.ID, PropertyID: toponym.ID, Scalar: propertymeta.TextScalar("Leeds"), Notes: []string{"Faded"},
	})
	if err != nil {
		t.Fatal(err)
	}
	return res.Observations[0]
}
