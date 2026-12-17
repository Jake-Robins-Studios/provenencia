package sources_test

import (
	"bytes"
	"errors"
	"os"
	"path/filepath"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts"
	"github.com/Jake-Robins-Studios/provenencia/core/database/artifacts/artifactstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer/evidencelayertest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibility"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibilitygrades"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibilitygrades/gradeorder"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcecredibilitygrades/sourcecredibilitygradestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"

	_ "github.com/Jake-Robins-Studios/provenencia/core/database/autoreconciler" // registers Verify's truth recompute
)

// derivedFromRecords is an entry another PR would register: it is emptied by
// any commit that reloads a Source record.
var derivedFromRecords = graphcache.RegisterWhole(graphcache.WholeEntry[string]{
	Name:        "sources_test.derived",
	DerivedFrom: []graphcache.Source{sources.Records},
})

// recordsFixture is evidencelayertest's catalog with the credibility grades.
func recordsFixture(t *testing.T) *evidencelayertest.Records {
	t.Helper()
	r := evidencelayertest.New(t)
	evidencelayertest.Must(t, sourcecredibilitygradestest.Install(r.C))
	return r
}

func gradeID(t *testing.T, r *evidencelayertest.Records, key string) []byte {
	t.Helper()
	g, err := sourcecredibilitygrades.Lookup(r.C, key, vocabkey.OriginProvenencia)
	evidencelayertest.Must(t, err)
	return g.ID
}

func setGrade(t *testing.T, r *evidencelayertest.Records, src sources.Source, key string) {
	t.Helper()
	id := gradeID(t, r, key)
	r.Run("set_source_credibility", func(tx *database.Tx) ([]rowchange.Change, error) {
		_, ch, err := sourcecredibility.Upsert(tx, evidencelayertest.UserID, sourcecredibility.UpsertInput{SourceID: src.ID, CredibilityGradeID: id})
		return ch, err
	})
}

// ingestFile stores a File with these bytes.
func ingestFile(t *testing.T, r *evidencelayertest.Records, content string) files.File {
	t.Helper()
	path := filepath.Join(t.TempDir(), "a.bin")
	evidencelayertest.Must(t, os.WriteFile(path, []byte(content), 0o644))
	res, err := ingest.File(r.C, path, evidencelayertest.UserID)
	evidencelayertest.Must(t, err)
	return res.File
}

func records(t *testing.T, r *evidencelayertest.Records) *sources.RecordIndex {
	t.Helper()
	idx, err := sources.RecordsOf(r.C.Graph())
	evidencelayertest.Must(t, err)
	return idx
}

// TestRecordsBuild: each Source's record carries its words, its grade read
// relative to the default, and the labels of its Artifacts.
func TestRecordsBuild(t *testing.T) {
	r := recordsFixture(t)
	register := r.Source
	file := ingestFile(t, r, "file-one")
	page2, err := artifactstest.Create(r.C, evidencelayertest.UserID, artifacts.CreateInput{SourceID: register.ID, Label: "Page 2", FileID: file.ID})
	evidencelayertest.Must(t, err)
	census, _ := r.NewSource("Census")
	gazette, _ := r.NewSource("Gazette")
	setGrade(t, r, register, "low_trust")
	setGrade(t, r, gazette, "high_trust")
	// Census keeps no Artifact in this case: its only Artifact is deleted.
	cArts, err := artifacts.ListBySource(r.C, census.ID)
	evidencelayertest.Must(t, err)
	r.Run("delete_artifact", func(tx *database.Tx) ([]rowchange.Change, error) {
		return artifacts.Delete(tx, evidencelayertest.UserID, cArts[0].ID)
	})

	idx := records(t, r)
	cases := []struct {
		name   string
		src    sources.Source
		key    string
		cred   int
		labels int
	}{
		{"low trust", register, "low_trust", -1, 2},
		{"no assessment", census, "", 0, 0},
		{"high trust", gazette, "high_trust", 1, 1},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got, ok := idx.Source(tc.src.ID)
			if !ok {
				t.Fatal("no record")
			}
			if got.Ref != tc.src.Ref || got.Title != tc.src.Title || !bytes.Equal(got.SourceTypeID, tc.src.SourceTypeID) {
				t.Fatalf("words %q %q %x", got.Ref, got.Title, got.SourceTypeID)
			}
			if got.CredibilityKey != tc.key || got.Credibility != tc.cred {
				t.Fatalf("credibility %q %d, want %q %d", got.CredibilityKey, got.Credibility, tc.key, tc.cred)
			}
			if got.Artifacts == nil || len(got.Artifacts) != tc.labels {
				t.Fatalf("artifacts %v, want %d", got.Artifacts, tc.labels)
			}
		})
	}
	rec, art, ok := idx.Artifact(page2.ID)
	if !ok || rec.Title != "Register" || art.Label != "Page 2" || !bytes.Equal(art.FileID, file.ID) {
		t.Fatalf("Artifact(page 2) = %q %q %x %v", rec.Title, art.Label, art.FileID, ok)
	}
	// A fileless Artifact has no File id.
	if _, art, ok := idx.Artifact(r.Artifact.ID); !ok || art.FileID != nil {
		t.Fatalf("Artifact(fileless) = %x %v", art.FileID, ok)
	}
	if _, _, ok := idx.Artifact(make([]byte, 16)); ok {
		t.Fatal("an unknown Artifact resolved")
	}
	if _, ok := idx.Source(make([]byte, 16)); ok {
		t.Fatal("an unknown Source resolved")
	}
}

// setSourceDate writes the Source's date through sources.SetDate.
func setSourceDate(r *evidencelayertest.Records, src sources.Source, date *datevalue.Value, mark valuemark.Mark) {
	r.Run("set_source_date", func(tx *database.Tx) ([]rowchange.Change, error) {
		_, ch, err := sources.SetDate(tx, evidencelayertest.UserID, src.ID, date, mark)
		return ch, err
	})
}

// TestRecordsDate: a record's Date is the Source's own date through settleDate,
// nil when undated or marked unknown.
func TestRecordsDate(t *testing.T) {
	cases := []struct {
		name     string
		date     *datevalue.Value
		mark     valuemark.Mark
		set      bool
		wantYear int
		wantNil  bool
	}{
		{name: "undated", wantNil: true},
		{name: "year", set: true, date: datevaluetest.YMD(1867, 0, 0), wantYear: 1867},
		{name: "supplied day", set: true, date: datevaluetest.YMD(1880, 6, 1), mark: valuemark.Mark{Supplied: true}, wantYear: 1880},
		{name: "unknown", set: true, mark: valuemark.Mark{Unknown: true}, wantNil: true},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			r := recordsFixture(t)
			if tc.set {
				setSourceDate(r, r.Source, tc.date, tc.mark)
			}
			r.C.Graph().Drop()
			rec, ok := records(t, r).Source(r.Source.ID)
			if !ok {
				t.Fatal("no record")
			}
			if tc.wantNil {
				if rec.Date != nil {
					t.Fatalf("Date %+v, want nil", rec.Date)
				}
				return
			}
			if rec.Date == nil || rec.Date.StartYear == nil || *rec.Date.StartYear != tc.wantYear {
				t.Fatalf("Date %+v, want year %d", rec.Date, tc.wantYear)
			}
			if tc.date.StartMonth != nil && (rec.Date.StartMonth == nil || *rec.Date.StartMonth != *tc.date.StartMonth || rec.Date.StartDay == nil || *rec.Date.StartDay != *tc.date.StartDay) {
				t.Fatalf("Date %+v lost its month or day", rec.Date)
			}
		})
	}
}

// TestRecordsBuildOutOfRangeGrade: a crafted grade order does not overflow the
// relative column to REAL, so the records still build.
func TestRecordsBuildOutOfRangeGrade(t *testing.T) {
	r := recordsFixture(t)
	db, err := r.C.DB()
	evidencelayertest.Must(t, err)
	_, err = db.Exec(`UPDATE source_credibility_grades SET sort_order = -9223372036854775807 WHERE key = ?`, gradeorder.DefaultKey)
	evidencelayertest.Must(t, err)
	_, err = writes.Call(r.C, writes.Op{Action: "upsert_source_credibility_grade"},
		func(tx *database.Tx) ([]byte, []rowchange.Change, error) {
			return sourcecredibilitygrades.UpsertTx(tx, sourcecredibilitygrades.Grade{Key: "crafted", Origin: vocabkey.OriginProvenencia, Label: "Crafted", SortOrder: 9223372036854775807})
		})
	evidencelayertest.Must(t, err)
	setGrade(t, r, r.Source, "crafted")
	rec, ok := records(t, r).Source(r.Source.ID)
	if !ok || rec.CredibilityKey != "crafted" || rec.Credibility <= 0 {
		t.Fatalf("record %+v %v", rec, ok)
	}
}

// TestRecordsApply: every write that changes a Source's words leaves the held
// records equal to a fresh build, and empties what is derived from them.
func TestRecordsApply(t *testing.T) {
	r := recordsFixture(t)
	g := r.C.Graph()
	src := r.Source
	records(t, r)
	letter, err := sourcetypestest.Upsert(r.C, sourcetypes.Type{Key: "letter", Origin: vocabkey.OriginProvenencia, Label: "Letter"})
	evidencelayertest.Must(t, err)
	var extra artifacts.Artifact

	// check runs a write; moves says whether it changes a Source's words, so
	// that the derived entry is emptied (true) or left held (false).
	check := func(t *testing.T, moves bool, write func()) {
		t.Helper()
		derivedFromRecords.Set(g, "held")
		write()
		if err := g.Verify(); err != nil {
			t.Fatalf("Verify after the write: %v", err)
		}
		_, held, _ := derivedFromRecords.Get(g)
		if moves && held {
			t.Fatal("the derived entry survived a commit that moves a Source's words")
		}
		if !moves && !held {
			t.Fatal("the derived entry was emptied by a commit that moves no Source's words")
		}
	}
	current := func(t *testing.T) sources.Record {
		t.Helper()
		rec, ok := records(t, r).Source(src.ID)
		if !ok {
			t.Fatal("the Source has no record")
		}
		return rec
	}
	update := func(s sources.Source) {
		r.Run("update_source", func(tx *database.Tx) ([]rowchange.Change, error) {
			return sources.Update(tx, evidencelayertest.UserID, s)
		})
	}

	t.Run("rename", func(t *testing.T) {
		check(t, true, func() { src.Title = "Parish register"; update(src) })
		if current(t).Title != "Parish register" {
			t.Fatal("title not updated")
		}
	})
	t.Run("type change", func(t *testing.T) {
		check(t, true, func() { src.SourceTypeID = letter; update(src) })
		if !bytes.Equal(current(t).SourceTypeID, letter) {
			t.Fatal("type not updated")
		}
	})
	t.Run("artifact create", func(t *testing.T) {
		check(t, true, func() {
			var err error
			extra, err = artifactstest.Create(r.C, evidencelayertest.UserID, artifacts.CreateInput{SourceID: src.ID, Label: "Page 1"})
			evidencelayertest.Must(t, err)
		})
		if _, art, ok := records(t, r).Artifact(extra.ID); !ok || art.Label != "Page 1" {
			t.Fatalf("new Artifact resolves to %q %v", art.Label, ok)
		}
	})
	t.Run("artifact relabel", func(t *testing.T) {
		check(t, true, func() {
			extra.Label = "Folio 1"
			r.Run("update_artifact", func(tx *database.Tx) ([]rowchange.Change, error) {
				return artifacts.Update(tx, evidencelayertest.UserID, extra, evidencegraphs.GraphLinks{})
			})
		})
		if _, art, _ := records(t, r).Artifact(extra.ID); art.Label != "Folio 1" {
			t.Fatalf("label %q", art.Label)
		}
	})
	t.Run("artifact file attach", func(t *testing.T) {
		file := ingestFile(t, r, "file-two")
		check(t, true, func() {
			r.Run("update_artifact", func(tx *database.Tx) ([]rowchange.Change, error) {
				return artifacts.AttachFile(tx, evidencelayertest.UserID, extra.ID, file.ID)
			})
		})
		if _, art, _ := records(t, r).Artifact(extra.ID); !bytes.Equal(art.FileID, file.ID) {
			t.Fatalf("file %x, want %x", art.FileID, file.ID)
		}
	})
	t.Run("credibility set", func(t *testing.T) {
		check(t, true, func() { setGrade(t, r, src, "high_trust") })
		if rec := current(t); rec.CredibilityKey != "high_trust" || rec.Credibility != 1 {
			t.Fatalf("credibility %q %d", rec.CredibilityKey, rec.Credibility)
		}
	})
	t.Run("observation edit", func(t *testing.T) {
		check(t, false, func() { r.Person(src, r.Artifact, "Ada") })
	})
	yearOf := func(t *testing.T) int {
		t.Helper()
		d := current(t).Date
		if d == nil || d.StartYear == nil {
			return 0
		}
		return *d.StartYear
	}
	t.Run("date set", func(t *testing.T) {
		check(t, true, func() { setSourceDate(r, src, datevaluetest.YMD(1867, 0, 0), valuemark.Mark{}) })
		if yearOf(t) != 1867 {
			t.Fatalf("date year %d", yearOf(t))
		}
	})
	t.Run("date edit", func(t *testing.T) {
		check(t, true, func() { setSourceDate(r, src, datevaluetest.YMD(1868, 0, 0), valuemark.Mark{}) })
		if yearOf(t) != 1868 {
			t.Fatalf("date year %d", yearOf(t))
		}
	})
	t.Run("date unknown", func(t *testing.T) {
		check(t, true, func() { setSourceDate(r, src, nil, valuemark.Mark{Unknown: true}) })
		if current(t).Date != nil {
			t.Fatal("an unknown date left a Date")
		}
	})
	t.Run("date clear", func(t *testing.T) {
		check(t, true, func() { setSourceDate(r, src, datevaluetest.YMD(1870, 0, 0), valuemark.Mark{}) })
		if yearOf(t) != 1870 {
			t.Fatalf("date year %d", yearOf(t))
		}
		check(t, true, func() { setSourceDate(r, src, nil, valuemark.Mark{}) })
		if current(t).Date != nil {
			t.Fatal("a cleared date left a Date")
		}
	})
	t.Run("observation date edit", func(t *testing.T) {
		check(t, false, func() { r.DatedBirth(src, r.Artifact, 1880) })
	})
	t.Run("artifact delete", func(t *testing.T) {
		check(t, true, func() {
			r.Run("delete_artifact", func(tx *database.Tx) ([]rowchange.Change, error) {
				return artifacts.Delete(tx, evidencelayertest.UserID, extra.ID)
			})
		})
		if _, _, ok := records(t, r).Artifact(extra.ID); ok {
			t.Fatal("the deleted Artifact still resolves")
		}
	})
	t.Run("source delete", func(t *testing.T) {
		var second sources.Source
		evidencelayertest.Must(t, writesCreate(r, &second))
		records(t, r)
		check(t, true, func() {
			r.Run("delete_source", func(tx *database.Tx) ([]rowchange.Change, error) {
				return sources.Delete(tx, evidencelayertest.UserID, second.ID)
			})
		})
		if _, ok := records(t, r).Source(second.ID); ok {
			t.Fatal("the deleted Source still resolves")
		}
	})
}

// TestRecordsApplySwap: two Artifacts that trade Sources in one write keep
// their new mappings, whichever order the write names the Sources in.
func TestRecordsApplySwap(t *testing.T) {
	for _, tc := range []struct {
		name  string
		order func(a, b []byte) [][]byte
	}{
		{"first then second", func(a, b []byte) [][]byte { return [][]byte{a, b} }},
		{"second then first", func(a, b []byte) [][]byte { return [][]byte{b, a} }},
	} {
		t.Run(tc.name, func(t *testing.T) {
			r := recordsFixture(t)
			g := r.C.Graph()
			s1, a := r.Source, r.Artifact
			s2, b := r.NewSource("Second")
			records(t, r)
			db, err := r.C.DB()
			evidencelayertest.Must(t, err)
			_, err = db.Exec(`UPDATE artifacts SET source_id = CASE id WHEN ? THEN ? ELSE ? END WHERE id IN (?, ?)`, a.ID, s2.ID, s1.ID, a.ID, b.ID)
			evidencelayertest.Must(t, err)
			evidencelayertest.Must(t, g.OnCommit(effects.Commit{Effects: effects.Set{Reads: []effects.ReadIDs{{Read: effects.ReadSourceRecords, IDs: tc.order(s1.ID, s2.ID)}}}}))
			if rec, _, ok := records(t, r).Artifact(b.ID); !ok || !bytes.Equal(rec.ID, s1.ID) {
				t.Fatalf("Artifact(B) = %x %v, want the first Source", rec.ID, ok)
			}
			if rec, _, ok := records(t, r).Artifact(a.ID); !ok || !bytes.Equal(rec.ID, s2.ID) {
				t.Fatalf("Artifact(A) = %x %v, want the second Source", rec.ID, ok)
			}
			evidencelayertest.Must(t, g.Verify())
		})
	}
}

func writesCreate(r *evidencelayertest.Records, out *sources.Source) error {
	typeID := r.Source.SourceTypeID
	s, _, err := writes.Run(r.C, writes.Op{Action: "create_source", UserID: evidencelayertest.UserID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, evidencelayertest.UserID, sources.CreateInput{SourceTypeID: typeID, Title: "Second"})
	})
	*out = s
	return err
}

// TestRecordsOf: a write's graph reads no records and builds none; a nil graph
// is a closed catalog.
func TestRecordsOf(t *testing.T) {
	r := recordsFixture(t)
	r.Run("probe", func(tx *database.Tx) ([]rowchange.Change, error) {
		queries := 0
		over := graphcache.Over(tx.Tx)
		over.SetQueryCounterForTest(func() { queries++ })
		if _, err := sources.RecordsOf(over); !errors.Is(err, database.ErrWholeOnWrite) {
			t.Fatalf("RecordsOf on a write's graph: %v", err)
		}
		if queries != 0 {
			t.Fatalf("a write's graph ran %d queries", queries)
		}
		return nil, nil
	})
	if _, err := sources.RecordsOf(nil); !errors.Is(err, database.ErrClosed) {
		t.Fatalf("RecordsOf(nil): %v", err)
	}
}
