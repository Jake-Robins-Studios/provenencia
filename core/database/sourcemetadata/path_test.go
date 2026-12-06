package sourcemetadata

import (
	"bytes"
	"reflect"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/citations/citationstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/dbtest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/valuemark"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
)

func TestReadPathsTx(t *testing.T) {
	c, userID := vocabWorld(t)
	ty := testType(t, c, userID, "Entry", sourcetypes.Formats{Full: "{meta.leaf|citation.label}."}, "leaf")
	src := newSource(t, c, userID, ty.ID, "Family Bible")
	if _, _, err := writes.Run(c, writes.Op{Action: "set_source_date", UserID: userID},
		func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
			return sources.SetDate(tx, userID, src.ID, datevaluetest.YMD(1880, 0, 0), valuemark.Mark{})
		}); err != nil {
		t.Fatal(err)
	}
	cited := newCited(t, c, userID, src, "Entry 12", citationstest.PageLocator)
	db := dbtest.MustDB(t, c)
	read := func(owners ...Owner) ([]Path, error) {
		t.Helper()
		tx, err := db.Begin()
		if err != nil {
			t.Fatal(err)
		}
		defer func() { _ = tx.Rollback() }()
		return ReadPathsTx(tx, owners)
	}
	srcOwner := sourceOwner(src.ID)
	var graphSource []byte
	if err := db.QueryRow(`SELECT source_id FROM evidence_graphs WHERE id = ?`, cited.graph.ID).Scan(&graphSource); err != nil {
		t.Fatal(err)
	}
	var artifactLabel, graphName string
	if err := db.QueryRow(`SELECT label FROM artifacts WHERE id = ?`, cited.artifact.ID).Scan(&artifactLabel); err != nil {
		t.Fatal(err)
	}
	if err := db.QueryRow(`SELECT name FROM evidence_graphs WHERE id = ?`, cited.graph.ID).Scan(&graphName); err != nil {
		t.Fatal(err)
	}

	t.Run("a Citation's owners, type and Source", func(t *testing.T) {
		got, err := read(cited.citation)
		if err != nil {
			t.Fatal(err)
		}
		want := []Owner{cited.citation, cited.graph, cited.artifact, srcOwner}
		if len(got) != 1 || !reflect.DeepEqual(got[0].Owners, want) {
			t.Fatalf("owners = %+v, want %+v", got, want)
		}
		if !bytes.Equal(got[0].SourceID, src.ID) || !bytes.Equal(got[0].SourceID, graphSource) || !bytes.Equal(got[0].TypeID, ty.ID) {
			t.Errorf("TypeID %x, SourceID %x; want %x, %x (the graph's Source %x)", got[0].TypeID, got[0].SourceID, ty.ID, src.ID, graphSource)
		}
	})
	t.Run("every built-in answers", func(t *testing.T) {
		got, err := read(cited.citation)
		if err != nil {
			t.Fatal(err)
		}
		v := ValuesOf(OwnerRows{}, got[0], nil)
		want := map[citationformat.Target]string{
			citationformat.SourceTitle: "Family Bible", citationformat.SourceType: "Entry",
			citationformat.ArtifactLabel: artifactLabel, citationformat.GraphName: graphName,
			citationformat.CitationLabel: "Entry 12", citationformat.CitationImage: "1",
		}
		for _, b := range citationformat.Builtins() {
			target := citationformat.Target{Level: b.Level, Builtin: b.Name}
			val := v.Resolve(target)
			if target == citationformat.SourceDate {
				if val.Date == nil {
					t.Errorf("%v has no date", target)
				}
				continue
			}
			if val.Text == "" || val.Text != want[target] {
				t.Errorf("%v = %q, want %q", target, val.Text, want[target])
			}
		}
	})
	t.Run("an Artifact and a graph read their own built-ins", func(t *testing.T) {
		got, err := read(cited.artifact, cited.graph)
		if err != nil {
			t.Fatal(err)
		}
		for i, o := range []Owner{cited.artifact, cited.graph} {
			if !reflect.DeepEqual(got[i].Owners, []Owner{o, srcOwner}) {
				t.Errorf("%s owners = %+v", o.Level, got[i].Owners)
			}
			for target := range got[i].builtins {
				if target.Level == vocabkey.LevelCitation {
					t.Errorf("%s path answers %v", o.Level, target)
				}
			}
		}
		if got[0].builtins[citationformat.ArtifactLabel].Text != artifactLabel || got[1].builtins[citationformat.GraphName].Text != graphName {
			t.Errorf("artifact %+v, graph %+v", got[0].builtins, got[1].builtins)
		}
	})
	t.Run("a Source is its own path", func(t *testing.T) {
		got, err := read(srcOwner)
		if err != nil || !reflect.DeepEqual(got[0].Owners, []Owner{srcOwner}) {
			t.Fatalf("got %+v, %v", got, err)
		}
	})
	t.Run("an owner with no row is a zero Path, in place", func(t *testing.T) {
		missing := Owner{Level: vocabkey.LevelCitation, ID: bytes.Repeat([]byte{9}, 16)}
		got, err := read(missing, cited.citation)
		if err != nil || len(got) != 2 || got[0].Owners != nil || len(got[1].Owners) != 4 {
			t.Fatalf("got %+v, %v", got, err)
		}
	})
	t.Run("a bad id or level is ErrInvalid", func(t *testing.T) {
		for _, o := range []Owner{
			{Level: vocabkey.LevelCitation, ID: make([]byte, 15)},
			{Level: "page", ID: make([]byte, 16)},
		} {
			if _, err := read(o); err != ErrInvalid {
				t.Errorf("%+v: err = %v, want ErrInvalid", o, err)
			}
		}
	})
}
