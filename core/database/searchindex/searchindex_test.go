package searchindex

import (
	"fmt"
	"maps"
	"reflect"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue/datevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue/namevaluetest"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey/vocabkeytest"
)

func TestMigrationCreatesSearchTables(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	var version int
	if err := db.QueryRow(`PRAGMA user_version`).Scan(&version); err != nil {
		t.Fatal(err)
	}
	if version < 20 {
		t.Fatalf("user_version %d, want >= 20", version)
	}
	for _, table := range []string{
		"catalog_search_docs",
		"catalog_search_fts",
		"catalog_search_fts_trigram",
		"catalog_search_meta",
	} {
		var name string
		err := db.QueryRow(
			`SELECT name FROM sqlite_master WHERE type IN ('table','view') AND name = ?`,
			table,
		).Scan(&name)
		if err != nil {
			t.Fatalf("missing %s: %v", table, err)
		}
	}
	// FTS5 must accept a write (requires -tags fts5).
	if err := Upsert(db, Document{
		Kind:         KindSourceType,
		EntityID:     "00000000-0000-0000-0000-000000000001",
		DisplayTitle: "Smoke",
		Title:        "Smoke",
		Secondary:    "smoke-key",
	}); err != nil {
		t.Fatalf("fts upsert: %v", err)
	}
	var n int
	if err := db.QueryRow(`SELECT COUNT(*) FROM catalog_search_fts WHERE catalog_search_fts MATCH 'smoke'`).Scan(&n); err != nil {
		t.Fatal(err)
	}
	if n != 1 {
		t.Fatalf("match count %d", n)
	}
	// Trigram index is substring-oriented; three+ chars should hit.
	if err := db.QueryRow(
		`SELECT COUNT(*) FROM catalog_search_fts_trigram WHERE catalog_search_fts_trigram MATCH 'smo'`,
	).Scan(&n); err != nil {
		t.Fatalf("trigram match: %v", err)
	}
	if n != 1 {
		t.Fatalf("trigram match count %d", n)
	}
}

func TestEventMatchTitleCoupleUsesTypeWord(t *testing.T) {
	tests := []struct {
		name  string
		label string
		want  string
	}{
		{name: "marriage", label: "Marriage", want: "Marriage of James and Mary"},
		{name: "engagement", label: "Engagement", want: "Engagement of James and Mary"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := eventMatchTitle(conclusionsummaries.EventSummary{
				Title: eventtitle.Plan{
					Rule: eventtitle.RuleCouple,
					Parts: eventtitle.Parts{
						TypeLabel: tt.label,
						Subjects: []eventtitle.Subject{
							{Name: &namevalue.Value{Form: "James"}},
							{Name: &namevalue.Value{Form: "Mary"}},
						},
					},
				},
			})
			if got != tt.want {
				t.Fatalf("got %q want %q", got, tt.want)
			}
		})
	}
}

func TestEventMatchTitleOrganizations(t *testing.T) {
	tests := []struct {
		rule eventtitle.Rule
		orgs []string
		want string
	}{
		{eventtitle.RuleOrganization, []string{"Acme"}, "Residence of Acme"},
		{eventtitle.RuleOrganizationCouple, []string{"Acme", "Bolt"}, "Residence of Acme and Bolt"},
		{eventtitle.RuleOrganizations, []string{"Acme", "Bolt", "Cog"}, "Residence of Acme et al."},
	}
	for _, tt := range tests {
		t.Run(string(tt.rule), func(t *testing.T) {
			got := eventMatchTitle(conclusionsummaries.EventSummary{
				Title: eventtitle.Plan{Rule: tt.rule, Parts: eventtitle.Parts{TypeLabel: "Residence", Organizations: tt.orgs}},
			})
			if got != tt.want {
				t.Fatalf("got %q want %q", got, tt.want)
			}
		})
	}
}

func TestMatchTextListsEachAlternateOnce(t *testing.T) {
	place := conclusionsummaries.PlaceSummary{Names: []string{"Montréal", "Ville-Marie"}, Parents: []string{"Québec"}}
	person := conclusionsummaries.PersonSummary{Name: &namevalue.Value{Form: "José Robins"}}
	org := conclusionsummaries.OrganizationSummary{Names: []string{"Smith", "Smith family"}}
	for _, tt := range []struct {
		name          string
		head          handleHead
		cached        []string
		wantTitle     string
		wantSecondary []string
	}{
		{
			name: "place", head: handleHead{id: "p", kind: vocabkey.Place},
			cached:    []string{"Montréal", "Montreal", "Ville-Marie", "Ville Marie"},
			wantTitle: "Montréal", wantSecondary: []string{"@\tVille-Marie", "Québec"},
		},
		{
			name: "person", head: handleHead{id: "p", kind: vocabkey.Person},
			cached:    []string{"José Robins", "Jose Robins", "JOSÉ ROBINS", "Joe Robins"},
			wantTitle: "José Robins", wantSecondary: []string{"=\tJoe Robins"},
		},
		{
			name: "label reading like the title adds no line", head: handleHead{id: "p", kind: vocabkey.Place, label: "montreal"},
			cached:    []string{"Montréal", "Montreal", "Ville-Marie", "Ville Marie"},
			wantTitle: "Montréal", wantSecondary: []string{"@\tVille-Marie", "Québec"},
		},
		{
			name: "a spelling that differs by a word break stays", head: handleHead{id: "p", kind: vocabkey.Place},
			cached:    []string{"Montréal", "Ville-Marie", "Villemarie"},
			wantTitle: "Montréal", wantSecondary: []string{"@\tVille-Marie", "@\tVillemarie", "Québec"},
		},
		{
			name: "organization", head: handleHead{id: "p", kind: vocabkey.Organization},
			cached:    []string{"Smith", "smith", "Smith family", "Smyth"},
			wantTitle: "Smith", wantSecondary: []string{"=\tSmith family", "=\tSmyth"},
		},
		{
			name: "organization with no summary row", head: handleHead{id: "q", kind: vocabkey.Organization},
			cached:    []string{"Smith", "Smith family"},
			wantTitle: "", wantSecondary: []string{"=\tSmith", "=\tSmith family"},
		},
	} {
		t.Run(tt.name, func(t *testing.T) {
			person.Entity.ID, place.Entity.ID, org.Entity.ID = []byte("p"), []byte("p"), []byte("p")
			summaries := conclusionsummaries.NewSummaries(
				conclusionsummaries.RowsOf([]conclusionsummaries.PersonSummary{person}),
				conclusionsummaries.RowsOf([]conclusionsummaries.PlaceSummary{place}),
				conclusionsummaries.RowsOf([]conclusionsummaries.OrganizationSummary{org}))
			title, secondary := matchText(tt.head, []byte(tt.head.id), tt.cached, summaries)
			if title != tt.wantTitle || !reflect.DeepEqual(secondary, tt.wantSecondary) {
				t.Fatalf("title %q secondary %q, want %q %q", title, secondary, tt.wantTitle, tt.wantSecondary)
			}
		})
	}
}

func TestFoldedSpelling(t *testing.T) {
	for _, tt := range []struct {
		raw  string
		want string
		ok   bool
	}{
		{"Søby", "soby", true},
		{"Montréal", "", false},
		{"Straße", "strasse", true},
		{"O'Brien", "obrien", true},
		{"D’Arcy", "darcy", true},
		{"1,200", "", false},
		{"scan.pdf", "", false},
		{"St.", "", false},
		{"soby", "", false},
	} {
		got, ok := FoldedSpelling(tt.raw)
		if got != tt.want || ok != tt.ok {
			t.Errorf("FoldedSpelling(%q) = (%q, %v), want (%q, %v)", tt.raw, got, ok, tt.want, tt.ok)
		}
	}
}

func TestFoldedWords(t *testing.T) {
	for _, tt := range []struct {
		texts []string
		want  string
	}{
		{[]string{"Ærøskøbing Havn"}, "aeroskobing"},
		{[]string{"Straße Straße"}, "strasse"},
		{[]string{"St. Søby"}, "soby"},
		{[]string{"Łask", "Søby", "Łask"}, "lask soby"},
		{[]string{""}, ""},
	} {
		if got := foldedWords(tt.texts...); got != tt.want {
			t.Errorf("foldedWords(%q) = %q, want %q", tt.texts, got, tt.want)
		}
	}
}

func TestMatchTextDropsAlternateTheFoldedColumnCovers(t *testing.T) {
	place := conclusionsummaries.PlaceSummary{Names: []string{"Søby", "Soby"}}
	place.Entity.ID = []byte("p")
	summaries := conclusionsummaries.NewSummaries(conclusionsummaries.RowsOf([]conclusionsummaries.PlaceSummary{place}))
	title, secondary := matchText(handleHead{id: "p", kind: vocabkey.Place}, []byte("p"), nil, summaries)
	if title != "Søby" || len(secondary) != 0 {
		t.Fatalf("title %q secondary %q", title, secondary)
	}
}

func TestMatchTextCarriesFoldedInNicknames(t *testing.T) {
	for _, tt := range []struct {
		form   string
		cached []string
		want   []string
	}{
		{"Thomas Smith", []string{"Thomas Smith", "Tomas Smyth"},
			[]string{"=\tTomas Smyth", "~\tthom", "~\tthos", "~\ttom", "~\ttommy"}},
		{"Tom Smith", nil, []string{"~\ttommy"}},
		{"Hannah Smith", nil, []string{"~\tanna", "~\tnan", "~\tnanny"}},
		{"Smith", nil, nil},
	} {
		t.Run(tt.form, func(t *testing.T) {
			person := conclusionsummaries.PersonSummary{Name: namevaluetest.Western(tt.form)}
			person.Entity.ID = []byte("p")
			summaries := conclusionsummaries.NewSummaries(conclusionsummaries.RowsOf([]conclusionsummaries.PersonSummary{person}))
			_, secondary := matchText(handleHead{id: "p", kind: vocabkey.Person}, []byte("p"), tt.cached, summaries)
			if !reflect.DeepEqual(secondary, tt.want) {
				t.Fatalf("secondary %q, want %q", secondary, tt.want)
			}
		})
	}
}

// An Event's search text follows its date line: the dating's two dates, not
// every as-of the event records.
func TestEventSecondaryIndexesDating(t *testing.T) {
	ymd := datevaluetest.YMD
	asOfs := func(ds ...*datevalue.Value) conclusionsummaries.EventSummary {
		var samples []datevalue.Value
		for _, d := range ds {
			samples = append(samples, *d)
		}
		return conclusionsummaries.EventSummary{Dating: valuecompare.DatingOf(nil, nil, nil, samples)}
	}
	if got := eventMatchSecondary(asOfs(ymd(1990, 1, 10), ymd(2015, 2, 10))); !reflect.DeepEqual(got, []string{"1990-01-10", "2015-02-10"}) {
		t.Errorf("two as-ofs indexed %q", got)
	}
	if got := eventMatchSecondary(asOfs(ymd(1990, 0, 0), ymd(2003, 0, 0), ymd(2015, 0, 0))); !reflect.DeepEqual(got, []string{"1990", "2015"}) {
		t.Errorf("three as-ofs indexed %q, want the middle year absent", got)
	}
	dated := conclusionsummaries.EventSummary{Dating: valuecompare.DatingOf(ymd(1849, 0, 0), nil, nil, nil)}
	if got := eventMatchSecondary(dated); !reflect.DeepEqual(got, []string{"1849"}) {
		t.Errorf("a date indexed %q", got)
	}
	if ProjectionVersion != 18 {
		t.Errorf("ProjectionVersion = %d, want 18", ProjectionVersion)
	}
}

// TestMatcherByKindIsBuilt holds matcherByKind to the primary kinds that have
// a search layer.
func TestMatcherByKindIsBuilt(t *testing.T) {
	got := slices.Sorted(maps.Keys(matcherByKind))
	want := slices.Sorted(slices.Values(vocabkeytest.Built(vocabkeytest.LayerSearch)))
	if !slices.Equal(got, want) {
		t.Fatalf("matcherByKind kinds = %v, want Built(LayerSearch) = %v", got, want)
	}
}

// The label titles a handle only when the title rule says so; otherwise it is a
// secondary line when it differs from the title, and a blank label is nothing.
func TestMatchTextLabelFollowsTitleSource(t *testing.T) {
	entity := func(label string) canonicalentities.Entity {
		return canonicalentities.Entity{ID: []byte("p"), Label: label}
	}
	labelled := conclusionsummaries.PlaceSummary{Entity: entity("  the old mill ")}
	named := conclusionsummaries.PlaceSummary{Entity: entity("Home"), Names: []string{"Leeds"}}
	blank := conclusionsummaries.PlaceSummary{Entity: entity("  ")}
	fire := conclusionsummaries.EventSummary{Entity: entity("the fire")}
	fire.Title.Rule = eventtitle.RuleLabel
	baptism := conclusionsummaries.EventSummary{Entity: entity("James's baptism?")}
	baptism.Title = eventtitle.Choose(eventtitle.Parts{ResearchLabel: "James's baptism?", TypeLabel: "Birth",
		Subjects: []eventtitle.Subject{{Name: &namevalue.Value{Form: "James"}}}})
	for _, tt := range []struct {
		name          string
		head          handleHead
		places        []conclusionsummaries.PlaceSummary
		events        []conclusionsummaries.EventSummary
		wantTitle     string
		wantSecondary []string
	}{
		{name: "a labelled nameless place", head: handleHead{id: "p", kind: vocabkey.Place, label: "  the old mill "},
			places: []conclusionsummaries.PlaceSummary{labelled}, wantTitle: "the old mill"},
		{name: "a named place keeps its label as a secondary line", head: handleHead{id: "p", kind: vocabkey.Place, label: "Home"},
			places: []conclusionsummaries.PlaceSummary{named}, wantTitle: "Leeds", wantSecondary: []string{"Home"}},
		{name: "a labelled event is titled by the label once", head: handleHead{id: "p", kind: vocabkey.Event, label: "the fire"},
			events: []conclusionsummaries.EventSummary{fire}, wantTitle: "the fire"},
		{name: "a labelled event with a subject is titled by the label", head: handleHead{id: "p", kind: vocabkey.Event, label: "James's baptism?"},
			events: []conclusionsummaries.EventSummary{baptism}, wantTitle: "James's baptism?"},
		{name: "a blank label is not the title", head: handleHead{id: "p", kind: vocabkey.Place, label: "  "},
			places: []conclusionsummaries.PlaceSummary{blank}, wantTitle: ""},
	} {
		t.Run(tt.name, func(t *testing.T) {
			summaries := conclusionsummaries.NewSummaries(conclusionsummaries.RowsOf(tt.events), conclusionsummaries.RowsOf(tt.places))
			title, secondary := matchText(tt.head, []byte("p"), nil, summaries)
			if title != tt.wantTitle || !reflect.DeepEqual(secondary, tt.wantSecondary) {
				t.Fatalf("title %q secondary %q, want %q %q", title, secondary, tt.wantTitle, tt.wantSecondary)
			}
		})
	}
}

// A handle with no summary row is titled the way a handle with no name is: by
// its label when it has one.
func TestMatchTextLabelTitlesWhenSummaryMissing(t *testing.T) {
	summaries := conclusionsummaries.NewSummaries()
	title, _ := matchText(handleHead{id: "p", kind: vocabkey.Place, label: "the mill"}, []byte("p"), nil, summaries)
	if title != "the mill" {
		t.Fatalf("title %q, want the mill", title)
	}
}

// TestUpsertStoresFieldKeys: Upsert writes each part's key, one sorted line
// per part, and a part with no word has no line.
func TestUpsertStoresFieldKeys(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tests := []struct {
		name string
		doc  Document
		want string
	}{
		{"a Source", Document{
			Kind: KindSource, Title: "Søby Kirke register", Ref: "SRC-F4N2P", Secondary: "Book",
			Body: "note:\tQuébec\nmetadata:\tRepository: Archives nationales",
		}, "metadata\trepositoryarchivesnationales\nnote\tquebec\nref\tf4n2p\nsecondary\tbook\ntitle\tsobykirkeregister"},
		{"a note of two lines", Document{
			Kind: KindSource, Title: "Letters", Body: "note:\tAda\nRobins",
		}, "note\tadarobins\ntitle\tletters"},
		{"a source type", Document{
			Kind: KindSourceType, Title: "Book", Secondary: "book Bound",
		}, "secondary\tbookbound\ntitle\tbook"},
		{"a person", Document{
			Kind: vocabkey.Person, Title: "Ada Robins", Secondary: "=\tAda Robbins",
		}, "secondary\t=adarobbins\ntitle\tadarobins"}, // the name tag's "=" is a symbol, which a key keeps, as the ranking key always did
	}
	for i, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			tt.doc.EntityID = fmt.Sprintf("00000000-0000-0000-0000-%012d", i+1)
			tt.doc.DisplayTitle = tt.doc.Title
			tx, err := db.Begin()
			if err != nil {
				t.Fatal(err)
			}
			defer tx.Rollback()
			if err := Upsert(tx, tt.doc); err != nil {
				t.Fatal(err)
			}
			var got string
			if err := tx.QueryRow(`SELECT field_keys FROM catalog_search_docs WHERE kind = ? AND entity_id = ?`,
				tt.doc.Kind, tt.doc.EntityID).Scan(&got); err != nil {
				t.Fatal(err)
			}
			if got != tt.want {
				t.Fatalf("field_keys %q, want %q", got, tt.want)
			}
			read := FieldKeys(got)
			for col, text := range ColumnTexts(tt.doc.Title, tt.doc.Ref, tt.doc.Secondary, tt.doc.Body) {
				if read[col] != MatchKey(text) {
					t.Errorf("%s: stored %q, MatchKey %q", col, read[col], MatchKey(text))
				}
			}
			if _, ok := read[ColFilename]; ok {
				t.Errorf("a filename line for a document with none: %q", got)
			}
		})
	}
}

// TestFieldKeysRoundTrip: the codec returns what it was given, and skips a
// stored line that is not name, tab, key.
func TestFieldKeysRoundTrip(t *testing.T) {
	if got := encodeFieldKeys(nil); got != "" {
		t.Fatalf("empty map encoded as %q", got)
	}
	if got := FieldKeys(""); len(got) != 0 {
		t.Fatalf("empty column read as %v", got)
	}
	texts := map[Column]string{ColTitle: "Søby Kirke", ColNote: "Québec\tregister\nof", ColFilename: "—"}
	read := FieldKeys(encodeFieldKeys(texts))
	if want := (map[Column]string{ColTitle: "sobykirke", ColNote: "quebecregisterof"}); !maps.Equal(read, want) {
		t.Fatalf("encoded and read %v, want %v", read, want)
	}
	if k := MatchKey("a\tb\nc\x00d|e\u2028f"); strings.ContainsAny(k, "\t\n") {
		t.Fatalf("a key holds a tab or newline: %q", k)
	}
	want := map[Column]string{ColNote: "a\x00b|c", ColTitle: "x"}
	var lines []string
	for _, c := range []Column{ColNote, ColTitle} {
		lines = append(lines, string(c)+"\t"+want[c])
	}
	if got := FieldKeys(strings.Join(lines, "\n")); !maps.Equal(got, want) {
		t.Fatalf("read %v, want %v", got, want)
	}
	if got := FieldKeys("x\ny\t\n" + string(ColNote) + "\tq"); !maps.Equal(got, map[Column]string{ColNote: "q"}) {
		t.Fatalf("read %v, want only notes", got)
	}
}
