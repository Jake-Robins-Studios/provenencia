package canonicalentities_test

import (
	"database/sql"
	"errors"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjecttypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab/subjectvocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

var userID = []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16}

func TestCanonicalEntities(t *testing.T) {
	tests := []struct {
		name string
		run  func(t *testing.T, c *database.Catalog)
	}{
		{
			name: "create mints ref from ref_prefix, not candidate prefix",
			run: func(t *testing.T, c *database.Catalog) {
				person := lookupType(t, c, "person")
				e, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{
						SubjectTypeID: person.ID, Label: " Mother of James ",
					})
				})
				if err != nil {
					t.Fatal(err)
				}
				if !ref.Valid(e.Ref) || !strings.HasPrefix(e.Ref, person.RefPrefix+"-") {
					t.Fatalf("ref %q prefix %q", e.Ref, person.RefPrefix)
				}
				if strings.HasPrefix(e.Ref, person.CandidateRefPrefix+"-") {
					t.Fatalf("minted candidate ref %q", e.Ref)
				}
				if e.Label != "Mother of James" || len(e.ID) != 16 {
					t.Fatalf("%+v", e)
				}
			},
		},
		{
			name: "count by type key excludes other types and merged handles",
			run: func(t *testing.T, c *database.Catalog) {
				person, place := lookupType(t, c, "person"), lookupType(t, c, "place")
				var persons []canonicalentities.Entity
				for i := 0; i < 3; i++ {
					e, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
						return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: person.ID})
					})
					if err != nil {
						t.Fatal(err)
					}
					persons = append(persons, e)
				}
				if _, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: place.ID})
				}); err != nil {
					t.Fatal(err)
				}
				db := dbtest.MustDB(t, c)
				if _, err := db.Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, persons[0].ID, persons[2].ID); err != nil {
					t.Fatal(err)
				}
				if n, err := canonicalentities.CountByTypeKey(c, "person"); err != nil || n != 2 {
					t.Fatalf("persons %d %v", n, err)
				}
				if n, err := canonicalentities.CountByTypeKey(c, "event"); err != nil || n != 0 {
					t.Fatalf("events %d %v", n, err)
				}
				if _, err := canonicalentities.CountByTypeKey(c, " "); err == nil {
					t.Fatal("blank key accepted")
				}
			},
		},
		{
			name: "create records one audit change",
			run: func(t *testing.T, c *database.Catalog) {
				place := lookupType(t, c, "place")
				e, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: place.ID})
				})
				if err != nil {
					t.Fatal(err)
				}
				db := dbtest.MustDB(t, c)
				action, revision := dbtest.LatestRevision(t, db)
				last := revision[len(revision)-1]
				if action != "create_canonical_entity" || last.EntityType != "canonical_entity" || string(last.EntityID) != string(e.ID) {
					t.Fatalf("%s %s", action, last.EntityType)
				}
				if last.Fields["ref"].New != e.Ref {
					t.Fatalf("%v", last.Fields)
				}
			},
		},
		{
			name: "unknown subject type rejected",
			run: func(t *testing.T, c *database.Catalog) {
				p6a1 := canonicalentities.CreateInput{SubjectTypeID: make([]byte, 16)}
				_, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, userID, p6a1)
				})
				if !errors.Is(err, canonicalentities.ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
		{
			name: "missing user rejected",
			run: func(t *testing.T, c *database.Catalog) {
				person := lookupType(t, c, "person")
				_, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: nil}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, nil, canonicalentities.CreateInput{SubjectTypeID: person.ID})
				})
				if !errors.Is(err, canonicalentities.ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
		{
			name: "get, get by ref, and list by type round-trip",
			run: func(t *testing.T, c *database.Catalog) {
				person := lookupType(t, c, "person")
				place := lookupType(t, c, "place")
				a, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: person.ID, Argument: "why"})
				})
				if err != nil {
					t.Fatal(err)
				}
				b, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: person.ID})
				})
				if err != nil {
					t.Fatal(err)
				}
				if _, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
					return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: place.ID})
				}); err != nil {
					t.Fatal(err)
				}
				got, err := canonicalentities.Get(c, a.ID)
				if err != nil || got.Ref != a.Ref || got.Argument != "why" || got.MergedIntoID != nil {
					t.Fatalf("%v %+v", err, got)
				}
				byRef, err := canonicalentities.GetByRef(c, b.Ref)
				if err != nil || string(byRef.ID) != string(b.ID) {
					t.Fatalf("%v %+v", err, byRef)
				}
				list, err := canonicalentities.ListByType(c, person.ID)
				if err != nil || len(list) != 2 {
					t.Fatalf("%v len=%d", err, len(list))
				}
				if _, err := canonicalentities.Get(c, make([]byte, 16)); !errors.Is(err, sql.ErrNoRows) {
					t.Fatalf("got %v", err)
				}
				if _, err := canonicalentities.GetByRef(c, "nope"); !errors.Is(err, canonicalentities.ErrInvalid) {
					t.Fatalf("got %v", err)
				}
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			tt.run(t, testCatalog(t))
		})
	}
}

func TestSetLabel(t *testing.T) {
	c := testCatalog(t)
	person, participation := lookupType(t, c, "person"), lookupType(t, c, vocabkey.BridgeParticipation)
	create := func(typeID []byte) canonicalentities.Entity {
		t.Helper()
		e, err := writes.Call(c, writes.Op{Action: "create_canonical_entity", UserID: userID}, func(tx *database.Tx) (canonicalentities.Entity, []rowchange.Change, error) {
			return canonicalentities.Create(tx, userID, canonicalentities.CreateInput{SubjectTypeID: typeID})
		})
		if err != nil {
			t.Fatal(err)
		}
		return e
	}
	set := func(id []byte, label string) (writes.Result, error) {
		return writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			return canonicalentities.SetLabel(tx, userID, id, label)
		})
	}
	stored := func(id []byte) string {
		t.Helper()
		e, err := canonicalentities.Get(c, id)
		if err != nil {
			t.Fatal(err)
		}
		return e.Label
	}
	e := create(person.ID)

	t.Run("set trims and records one updated change", func(t *testing.T) {
		var changes []rowchange.Change
		res, err := writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			var err error
			changes, err = canonicalentities.SetLabel(tx, userID, e.ID, " Mother of James ")
			return changes, err
		})
		if err != nil || res.Revision == 0 {
			t.Fatalf("%v %+v", err, res)
		}
		if stored(e.ID) != "Mother of James" {
			t.Fatalf("stored %q", stored(e.ID))
		}
		if len(changes) != 1 || changes[0].EntityType != "canonical_entity" || changes[0].Action != "update" || len(changes[0].Fields) != 1 {
			t.Fatalf("%+v", changes)
		}
		d := changes[0].Fields["label"]
		if d.Old != nil || d.New != "Mother of James" {
			t.Fatalf("diff %+v", d)
		}
	})
	t.Run("the same label again writes nothing", func(t *testing.T) {
		res, err := set(e.ID, "Mother of James")
		if err != nil || res.Revision != 0 {
			t.Fatalf("%v %+v", err, res)
		}
	})
	t.Run("blank on a labeled handle clears to NULL", func(t *testing.T) {
		var changes []rowchange.Change
		if _, err := writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
			var err error
			changes, err = canonicalentities.SetLabel(tx, userID, e.ID, "")
			return changes, err
		}); err != nil {
			t.Fatal(err)
		}
		var isNull bool
		if err := dbtest.MustDB(t, c).QueryRow(`SELECT label IS NULL FROM canonical_entities WHERE id = ?`, e.ID).Scan(&isNull); err != nil || !isNull {
			t.Fatalf("null %v %v", isNull, err)
		}
		if d := changes[0].Fields["label"]; d.Old != "Mother of James" || d.New != nil {
			t.Fatalf("diff %+v", d)
		}
	})
	t.Run("blank on an unlabeled handle writes nothing", func(t *testing.T) {
		for _, blank := range []string{"", "  "} {
			if res, err := set(e.ID, blank); err != nil || res.Revision != 0 {
				t.Fatalf("%q: %v %+v", blank, err, res)
			}
		}
	})
	t.Run("an association handle takes a label", func(t *testing.T) {
		p := create(participation.ID)
		if _, err := set(p.ID, "the Smith homestead"); err != nil || stored(p.ID) != "the Smith homestead" {
			t.Fatalf("%v %q", err, stored(p.ID))
		}
	})
	t.Run("invalid input", func(t *testing.T) {
		merged := create(person.ID)
		if _, err := dbtest.MustDB(t, c).Exec(`UPDATE canonical_entities SET merged_into_id = ? WHERE id = ?`, e.ID, merged.ID); err != nil {
			t.Fatal(err)
		}
		unknown := make([]byte, 16)
		unknown[0] = 9
		for name, run := range map[string]func(tx *database.Tx) ([]rowchange.Change, error){
			"unknown id": func(tx *database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetLabel(tx, userID, unknown, "x")
			},
			"merged handle": func(tx *database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetLabel(tx, userID, merged.ID, "x")
			},
			"short id": func(tx *database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetLabel(tx, userID, e.ID[:15], "x")
			},
			"nil tx": func(*database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetLabel(nil, userID, e.ID, "x")
			},
			"nil user": func(tx *database.Tx) ([]rowchange.Change, error) {
				return canonicalentities.SetLabel(tx, nil, e.ID, "x")
			},
		} {
			if _, err := writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, run); !errors.Is(err, canonicalentities.ErrInvalid) {
				t.Fatalf("%s: got %v", name, err)
			}
		}
	})
}

func lookupType(t *testing.T, c *database.Catalog, key string) subjecttypes.Type {
	t.Helper()
	st, err := subjecttypes.Lookup(c, key, vocabkey.OriginProvenencia)
	if err != nil {
		t.Fatal(err)
	}
	return st
}

func testCatalog(t *testing.T) *database.Catalog {
	t.Helper()
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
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
	return c
}
