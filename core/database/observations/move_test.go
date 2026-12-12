package observations_test

import (
	"bytes"
	"errors"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/connect"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations/observationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjects/subjectstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab/subjectvocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/locator"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

type moveFixture struct {
	c        *database.Catalog
	userID   []byte
	source   sources.Source
	graph    []byte
	artifact artifacts.Artifact
	alice    subjects.Subject
	bob      subjects.Subject
	club     subjects.Subject
	toponym  properties.Property
	place    subjects.Subject
	likeness properties.Property
}

func newMoveFixture(t *testing.T) moveFixture {
	t.Helper()
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	ur, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Tester", ur); err != nil {
		t.Fatal(err)
	}
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	typeID, err := sourcetypestest.Upsert(c, sourcetypes.Type{Key: "book", Origin: vocabkey.OriginProvenencia, Label: "Book"})
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Deed book"})
	})
	if err != nil {
		t.Fatal(err)
	}
	art := observationstest.FileArtifact(t, c, userID, src.ID)
	personType, err := subjecttypes.Lookup(c, "person", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	orgType, err := subjecttypes.Lookup(c, "organization", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	placeType, err := subjecttypes.Lookup(c, "place", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	graph := evidencegraphstest.SoleGraph(t, c, src.ID).ID
	lookup := func(key string) properties.Property {
		p, err := properties.Lookup(c, key, vocabkey.OriginProvenencia)
		if err != nil {
			t.Fatal(err)
		}
		return p
	}
	return moveFixture{
		c: c, userID: userID, source: src, graph: graph, artifact: art,
		alice:    subjectstest.At(t, c, userID, graph, personType.ID, "Alice", subjects.Placement{GridX: 0, GridY: 0}),
		bob:      subjectstest.At(t, c, userID, graph, personType.ID, "Bob", subjects.Placement{GridX: 4, GridY: 0}),
		club:     subjectstest.At(t, c, userID, graph, orgType.ID, "Guild", subjects.Placement{GridX: 4, GridY: 4}),
		place:    subjectstest.At(t, c, userID, graph, placeType.ID, "", subjects.Placement{GridX: 8, GridY: 0}),
		toponym:  lookup("toponym"),
		likeness: lookup("likeness"),
	}
}

func pageLocator(page int) string {
	return `{"version":1,"selectors":[{"type":"page","artifact_page":` + string(rune('0'+page)) + `}]}`
}

func (f moveFixture) cite(t *testing.T, page int, inputs ...observations.Input) citations.CreateResult {
	t.Helper()
	res, _, err := observationstest.Cite(f.c, f.userID, f.graph, f.artifact.ID, pageLocator(page), inputs...)
	if err != nil {
		t.Fatal(err)
	}
	return res
}

func (f moveFixture) move(id, citationID []byte) ([]observations.Observation, []rowchange.Change, error) {
	var changes []rowchange.Change
	rows, err := writes.Call(f.c, writes.Op{Action: "move_observation", UserID: f.userID}, func(tx *database.Tx) ([]observations.Observation, []rowchange.Change, error) {
		r, ch, err := observations.Move(tx, f.userID, id, citationID)
		changes = ch
		return r, ch, err
	})
	return rows, changes, err
}

func (f moveFixture) citationOf(t *testing.T, id []byte) []byte {
	t.Helper()
	var cid []byte
	if err := dbtest.MustDB(t, f.c).QueryRow(`SELECT citation_id FROM observations WHERE id = ?`, id).Scan(&cid); err != nil {
		t.Fatal(err)
	}
	return cid
}

// membership files Alice and Bob as spouses with a Date row, the three rows of
// the connection on one Citation and the Date on the same Citation.
type membership struct {
	cit      citations.Citation
	bridge   subjects.Subject
	edgeA    observations.Observation
	edgeB    observations.Observation
	typeRow  observations.Observation
	dateRow  observations.Observation
	dateProp properties.Property
}

func (f moveFixture) join(t *testing.T) membership {
	t.Helper()
	lookup := func(key string) properties.Property {
		p, err := properties.Lookup(f.c, key, vocabkey.OriginProvenencia)
		if err != nil {
			t.Fatal(err)
		}
		return p
	}
	personProp, orgProp, roleProp, dateProp := lookup("person"), lookup("organization"), lookup("membership_role"), lookup("date")
	member, err := propertyterms.Lookup(f.c, roleProp.ID, "member", vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	res, err := writes.Call(f.c, writes.Op{Action: "create_cited_bridge", UserID: f.userID}, func(tx *database.Tx) (connect.Result, []rowchange.Change, error) {
		return connect.CreateCitedBridge(tx, f.userID, connect.CreateInput{
			FromSubjectID: f.alice.ID, ToSubjectID: f.club.ID, BridgeTypeKey: "organization_membership",
			Citation: citations.CreateInput{ArtifactID: f.artifact.ID, LocatorJSON: pageLocator(1)},
			Observations: []observations.Input{
				{PropertyID: personProp.ID, ValueSubjectID: f.alice.ID},
				{PropertyID: orgProp.ID, ValueSubjectID: f.club.ID},
				{PropertyID: roleProp.ID, ValueTermID: member.ID},
			},
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	year := 1880
	added, err := writes.Call(f.c, writes.Op{Action: "add_observations", UserID: f.userID}, func(tx *database.Tx) ([]observations.Observation, []rowchange.Change, error) {
		return observations.AddToCitation(tx, f.userID, res.Citation.ID, []observations.Input{{
			SubjectID: res.Subject.ID, PropertyID: dateProp.ID,
			Date: &datevalue.Value{Kind: datevalue.KindPoint, StartYear: &year},
		}})
	})
	if err != nil {
		t.Fatal(err)
	}
	m := membership{cit: res.Citation, bridge: res.Subject, dateRow: added[0], dateProp: dateProp}
	for _, o := range res.Observations {
		switch string(o.PropertyID) {
		case string(personProp.ID):
			m.edgeA = o
		case string(orgProp.ID):
			m.edgeB = o
		case string(roleProp.ID):
			m.typeRow = o
		}
	}
	return m
}

func TestMove(t *testing.T) {
	t.Run("a text row keeps its id, ref and note", func(t *testing.T) {
		f := newMoveFixture(t)
		from := f.cite(t, 1, observations.Input{
			SubjectID: f.place.ID, PropertyID: f.toponym.ID, Scalar: propertymeta.TextScalar("Leeds"),
			Notes: []string{"check the census"},
		})
		to := f.cite(t, 2)
		row := from.Observations[0]
		rows, changes, err := f.move(row.ID, to.Citation.ID)
		if err != nil {
			t.Fatal(err)
		}
		if len(rows) != 1 || !bytes.Equal(rows[0].ID, row.ID) || rows[0].Ref != row.Ref || !bytes.Equal(rows[0].CitationID, to.Citation.ID) {
			t.Fatalf("rows %+v", rows)
		}
		if !bytes.Equal(f.citationOf(t, row.ID), to.Citation.ID) {
			t.Fatal("stored citation not moved")
		}
		if n := dbtest.Count(t, dbtest.MustDB(t, f.c), `SELECT COUNT(*) FROM observation_notes WHERE observation_id = ?`, row.ID); n != 1 {
			t.Fatalf("notes %d", n)
		}
		if len(changes) != 1 || changes[0].EntityType != "observation" || changes[0].Action != rowchange.ActionUpdate {
			t.Fatalf("changes %+v", changes)
		}
		diff, ok := changes[0].Fields["citation_id"]
		if !ok || len(changes[0].Fields) != 1 || diff.Old != database.UUIDString(from.Citation.ID) || diff.New != database.UUIDString(to.Citation.ID) {
			t.Fatalf("fields %+v", changes[0].Fields)
		}
	})

	t.Run("an edge row moves the connection and leaves the date", func(t *testing.T) {
		f := newMoveFixture(t)
		m := f.join(t)
		to := f.cite(t, 2)
		rows, changes, err := f.move(m.edgeA.ID, to.Citation.ID)
		if err != nil {
			t.Fatal(err)
		}
		if len(rows) != 3 || len(changes) != 3 {
			t.Fatalf("rows %d changes %d", len(rows), len(changes))
		}
		for _, o := range []observations.Observation{m.edgeA, m.edgeB, m.typeRow} {
			if !bytes.Equal(f.citationOf(t, o.ID), to.Citation.ID) {
				t.Fatalf("row %s did not move", o.Ref)
			}
		}
		if !bytes.Equal(f.citationOf(t, m.dateRow.ID), m.cit.ID) {
			t.Fatal("the date row moved")
		}
	})

	t.Run("the type row moves the connection", func(t *testing.T) {
		f := newMoveFixture(t)
		m := f.join(t)
		to := f.cite(t, 2)
		rows, _, err := f.move(m.typeRow.ID, to.Citation.ID)
		if err != nil {
			t.Fatal(err)
		}
		if len(rows) != 3 {
			t.Fatalf("rows %d", len(rows))
		}
		for _, o := range []observations.Observation{m.edgeA, m.edgeB, m.typeRow} {
			if !bytes.Equal(f.citationOf(t, o.ID), to.Citation.ID) {
				t.Fatalf("row %s did not move", o.Ref)
			}
		}
		if !bytes.Equal(f.citationOf(t, m.dateRow.ID), m.cit.ID) {
			t.Fatal("the date row moved")
		}
	})

	t.Run("a date row moves alone", func(t *testing.T) {
		f := newMoveFixture(t)
		m := f.join(t)
		to := f.cite(t, 2)
		rows, _, err := f.move(m.dateRow.ID, to.Citation.ID)
		if err != nil || len(rows) != 1 {
			t.Fatalf("%v rows %d", err, len(rows))
		}
		if !bytes.Equal(f.citationOf(t, m.dateRow.ID), to.Citation.ID) || !bytes.Equal(f.citationOf(t, m.edgeA.ID), m.cit.ID) {
			t.Fatal("wrong rows moved")
		}
	})

	t.Run("only the facets on the named row's Citation move", func(t *testing.T) {
		f := newMoveFixture(t)
		m := f.join(t)
		other := f.cite(t, 2)
		to := f.cite(t, 3)
		if _, err := dbtest.MustDB(t, f.c).Exec(`UPDATE observations SET citation_id = ? WHERE id = ?`, other.Citation.ID, m.edgeB.ID); err != nil {
			t.Fatal(err)
		}
		rows, _, err := f.move(m.edgeA.ID, to.Citation.ID)
		if err != nil || len(rows) != 2 {
			t.Fatalf("%v rows %d", err, len(rows))
		}
		if !bytes.Equal(f.citationOf(t, m.edgeB.ID), other.Citation.ID) {
			t.Fatal("the row on the other Citation moved")
		}
		if !bytes.Equal(f.citationOf(t, m.edgeA.ID), to.Citation.ID) || !bytes.Equal(f.citationOf(t, m.typeRow.ID), to.Citation.ID) {
			t.Fatal("the named row's facets did not move")
		}
	})

	t.Run("another graph's Citation is refused", func(t *testing.T) {
		f := newMoveFixture(t)
		from := f.cite(t, 1, observations.Input{SubjectID: f.place.ID, PropertyID: f.toponym.ID, Scalar: propertymeta.TextScalar("Leeds")})
		art2, err := artifactstest.Create(f.c, f.userID, artifacts.CreateInput{SourceID: f.source.ID, Label: "Second"})
		if err != nil {
			t.Fatal(err)
		}
		g2 := evidencegraphstest.Create(t, f.c, f.userID, f.source.ID, "Second graph", art2.ID)
		res, _, err := observationstest.Cite(f.c, f.userID, g2.ID, art2.ID, pageLocator(1))
		if err != nil {
			t.Fatal(err)
		}
		if _, _, err := f.move(from.Observations[0].ID, res.Citation.ID); !errors.Is(err, observations.ErrOtherGraph) {
			t.Fatalf("got %v", err)
		}
		if !bytes.Equal(f.citationOf(t, from.Observations[0].ID), from.Citation.ID) {
			t.Fatal("row moved")
		}
	})

	t.Run("an unknown Citation or row is refused", func(t *testing.T) {
		f := newMoveFixture(t)
		from := f.cite(t, 1, observations.Input{SubjectID: f.place.ID, PropertyID: f.toponym.ID, Scalar: propertymeta.TextScalar("Leeds")})
		missing := bytes.Repeat([]byte{7}, 16)
		if _, _, err := f.move(from.Observations[0].ID, missing); !errors.Is(err, observations.ErrInvalid) {
			t.Fatalf("citation: %v", err)
		}
		if _, _, err := f.move(missing, from.Citation.ID); !errors.Is(err, observations.ErrInvalid) {
			t.Fatalf("row: %v", err)
		}
	})

	t.Run("the same Citation writes nothing", func(t *testing.T) {
		f := newMoveFixture(t)
		from := f.cite(t, 1, observations.Input{SubjectID: f.place.ID, PropertyID: f.toponym.ID, Scalar: propertymeta.TextScalar("Leeds")})
		rows, changes, err := f.move(from.Observations[0].ID, from.Citation.ID)
		if err != nil || len(rows) != 1 || len(changes) != 0 {
			t.Fatalf("%v rows %d changes %d", err, len(rows), len(changes))
		}
	})
}

func TestMovePicture(t *testing.T) {
	likeness := func(f moveFixture) observations.Input {
		return observations.Input{
			SubjectID: f.alice.ID, PropertyID: f.likeness.ID,
			Depiction: &observations.DepictionInput{RegionJSON: observationstest.LikenessRegion, ImagePath: observationstest.Crop(t, 300, 200, 128)},
		}
	}
	setup := func(t *testing.T) (moveFixture, citations.CreateResult) {
		f := newMoveFixture(t)
		res, _, err := observationstest.SaveCitation(f.c, f.userID, f.graph, f.artifact, likeness(f))
		if err != nil {
			t.Fatal(err)
		}
		return f, res
	}

	t.Run("a Citation on the same page of the same Artifact", func(t *testing.T) {
		f, res := setup(t)
		to := f.cite(t, 1)
		rows, _, err := f.move(res.Observations[0].ID, to.Citation.ID)
		if err != nil || len(rows) != 1 {
			t.Fatalf("%v", err)
		}
		if !bytes.Equal(rows[0].ValueDepictionID, res.Observations[0].ValueDepictionID) {
			t.Fatal("picture changed")
		}
	})
	t.Run("a Citation on another page is refused", func(t *testing.T) {
		f, res := setup(t)
		to := f.cite(t, 4)
		if _, _, err := f.move(res.Observations[0].ID, to.Citation.ID); !errors.Is(err, observations.ErrPictureOffPage) {
			t.Fatalf("got %v", err)
		}
		if !bytes.Equal(f.citationOf(t, res.Observations[0].ID), res.Citation.ID) {
			t.Fatal("row moved")
		}
	})
	t.Run("a Citation on another Artifact is refused", func(t *testing.T) {
		f, res := setup(t)
		art2 := observationstest.FileArtifact(t, f.c, f.userID, f.source.ID)
		to, _, err := observationstest.Cite(f.c, f.userID, f.graph, art2.ID, pageLocator(1))
		if err != nil {
			t.Fatal(err)
		}
		if _, _, err := f.move(res.Observations[0].ID, to.Citation.ID); !errors.Is(err, observations.ErrPictureOffPage) {
			t.Fatalf("got %v", err)
		}
	})
	t.Run("an insert with a region on another page keeps the locator's error", func(t *testing.T) {
		f := newMoveFixture(t)
		in := likeness(f)
		in.Depiction.RegionJSON = `{"version":1,"selectors":[{"type":"page","artifact_page":2},{"type":"region","unit":"normalized","points":[{"x":0.1,"y":0.1},{"x":0.4,"y":0.1},{"x":0.4,"y":0.5}]}]}`
		if _, _, err := observationstest.SaveCitation(f.c, f.userID, f.graph, f.artifact, in); !errors.Is(err, locator.ErrInvalid) {
			t.Fatalf("got %v", err)
		}
	})
}
