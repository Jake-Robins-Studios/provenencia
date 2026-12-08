package effects

import (
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

// TestEveryNonSkipTableHasAnEntry checks the registry against catalogmodel.
// Every table outside the skip bucket has an entry, including an explicit
// empty one. Skip tables stay out: project, audit, search docs, and the
// auto-reconciler. A path that names a missing foreign key panics in init,
// so this test only runs when every declared edge exists.
func TestEveryNonSkipTableHasAnEntry(t *testing.T) {
	seen := map[string]struct{}{}
	for _, table := range catalogmodel.Tables {
		if table.Bucket == catalogmodel.BucketSkip {
			if _, ok := registry[table.Name]; ok {
				t.Errorf("skip table %s has an effects entry", table.Name)
			}
			continue
		}
		if _, ok := registry[table.Name]; !ok {
			t.Errorf("no effects entry for %s", table.Name)
		}
		seen[table.Name] = struct{}{}
	}
	for name := range registry {
		if _, ok := seen[name]; !ok {
			t.Errorf("effects entry for unknown table %s", name)
		}
	}
}

// TestCascadeIntoNonEmptyEffectIsAudited checks that a CASCADE into a table
// with effects is Audited. Official deletes release and audit those rows
// first. A silent cascade is allowed only into an empty effect, such as
// layout or name-value parts. This pairs with deleteimpact's facet-release
// check, which requires a release for each audited CASCADE.
func TestCascadeIntoNonEmptyEffectIsAudited(t *testing.T) {
	for _, fk := range catalogmodel.FKs {
		if fk.OnDelete != "CASCADE" {
			continue
		}
		eff, ok := registry[fk.From]
		if !ok || !hasWork(eff) {
			continue
		}
		if !fk.Audited {
			t.Errorf("%s.%s cascades into a table with effects and is not Audited", fk.From, fk.Column)
		}
	}
}

// TestGradeTablesHaveNoHandles checks that credibility grades are an explicit
// empty effect. They are seed-stable: a grade edit must not fan out to every
// handle weighed by sort order. Source credibility grades are seed-locked in
// deleteimpact.
func TestGradeTablesHaveNoHandles(t *testing.T) {
	for _, name := range []string{"source_credibility_grades"} {
		eff, ok := registry[name]
		if !ok {
			t.Fatalf("missing %s", name)
		}
		if !eff.Unaudited || !eff.Handles.zero() || len(eff.Lists) > 0 {
			t.Fatalf("%s should be an Unaudited effect, got %+v", name, eff)
		}
	}
}

func hasWork(e Effect) bool {
	for _, p := range e.paths() {
		if !p.zero() {
			return true
		}
	}
	return len(e.Search) > 0 || len(e.Lists) > 0
}

// TestSourceEvidenceIsNotActivity pins which tables move a Source's evidence
// (Effect.EvidenceGraph: what the Evidence graph cache loads) and which move
// its last activity (Effect.SourceScope: the audit source scope). Identity
// claims change the evidence graph but have never been audited under a Source.
// An Artifact moves neither graph rows nor reads: its links and Citations do.
// A Source row names no graph: its words live in the Source records.
func TestSourceEvidenceIsNotActivity(t *testing.T) {
	tests := []struct {
		table    string
		evidence bool
		activity bool
	}{
		{"sources", false, true},
		{"source_notes", false, true},
		{"source_metadata", false, true},
		{"source_metadata_layout", false, true},
		{"artifact_metadata", false, true},
		{"artifact_metadata_layout", false, true},
		{"evidence_graph_metadata", false, true},
		{"evidence_graph_metadata_layout", false, true},
		{"citation_metadata", true, true},
		{"citation_metadata_layout", false, true},
		{"source_credibility_assessments", false, true},
		{"evidence_graphs", true, true},
		{"evidence_graph_artifacts", false, true},
		{"files", false, true},
		{"citation_notes", false, true},
		{"observation_notes", false, true},
		{"artifacts", false, true},
		{"citations", true, true},
		{"observations", true, true},
		{"subjects", true, true},
		{"date_values", true, true},
		{"name_values", true, true},
		{"identity_claims", true, false},
	}
	for _, tt := range tests {
		t.Run(tt.table, func(t *testing.T) {
			eff, ok := registry[tt.table]
			if !ok {
				t.Fatalf("no entry for %s", tt.table)
			}
			if got := !eff.EvidenceGraph.zero(); got != tt.evidence {
				t.Errorf("EvidenceGraph set = %v, want %v", got, tt.evidence)
			}
			if got := !eff.SourceScope.zero(); got != tt.activity {
				t.Errorf("SourceScope set = %v, want %v", got, tt.activity)
			}
		})
	}
}

// TestPropertyUsageList pins when a change moves the Properties page's used-by
// counts: an Observation create, delete or property_id edit, and any Property
// term write.
func TestPropertyUsageList(t *testing.T) {
	text := map[string]rowchange.FieldDiff{"value_text": {Old: "a", New: "b"}}
	prop := map[string]rowchange.FieldDiff{"property_id": {Old: []byte{1}, New: []byte{2}}}
	label := map[string]rowchange.FieldDiff{"label": {Old: "a", New: "b"}}
	tests := []struct {
		name      string
		table     string
		ch        rowchange.Change
		want      bool
		wantUsage bool
	}{
		{"create", "observations", rowchange.Change{Action: rowchange.ActionCreate, Fields: text}, true, true},
		{"delete", "observations", rowchange.Change{Action: rowchange.ActionDelete, Fields: text}, true, true},
		{"text edit", "observations", rowchange.Change{Action: rowchange.ActionUpdate, Fields: text}, false, false},
		{"property edit", "observations", rowchange.Change{Action: rowchange.ActionUpdate, Fields: prop}, true, true},
		{"subject create", "subjects", rowchange.Change{Action: rowchange.ActionCreate, Fields: text}, false, false},
		{"term create", "property_terms", rowchange.Change{Action: rowchange.ActionCreate, Fields: label}, true, true},
		{"term delete", "property_terms", rowchange.Change{Action: rowchange.ActionDelete, Fields: label}, true, true},
		{"term label edit", "property_terms", rowchange.Change{Action: rowchange.ActionUpdate, Fields: label}, true, true},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			eff := registry[tt.table]
			if got := eff.movesLists(tt.ch); got != tt.want {
				t.Errorf("movesLists = %v, want %v", got, tt.want)
			}
			if tt.want && slices.Contains(eff.listsFor(tt.ch), ListPropertyUsage) != tt.wantUsage {
				t.Errorf("listsFor holds property_usage = %v, want %v", !tt.wantUsage, tt.wantUsage)
			}
		})
	}
}

// TestEvidenceGraphPathsEndAtGraphs pins which tables name Evidence graphs and
// that every such path ends at evidence_graphs.
func TestEvidenceGraphPathsEndAtGraphs(t *testing.T) {
	want := []string{
		"citations", "observations", "subjects", "citation_metadata",
		"evidence_graphs", "identity_claims",
		"date_values", "name_values", "depiction_values", "source_metadata_fields",
	}
	var got []string
	for table, eff := range registry {
		if eff.EvidenceGraph.zero() {
			continue
		}
		got = append(got, table)
		end, err := eff.EvidenceGraph.check(table)
		if err != nil {
			t.Errorf("%s: %v", table, err)
			continue
		}
		if end != "evidence_graphs" {
			t.Errorf("%s: EvidenceGraph ends at %s, want evidence_graphs", table, end)
		}
	}
	slices.Sort(got)
	slices.Sort(want)
	if !slices.Equal(got, want) {
		t.Errorf("tables with an EvidenceGraph path = %v, want %v", got, want)
	}
}

// TestListsValidate pins that a bad Lists declaration does not validate.
func TestListsValidate(t *testing.T) {
	if err := (Effect{Unaudited: true, Lists: []List{ListPropertyVocabulary}}).validate("x"); err == nil {
		t.Fatal("an Unaudited entry with Lists validated")
	}
	if err := (Effect{Lists: []List{"nope"}}).validate("x"); err == nil {
		t.Fatal("an undeclared list validated")
	}
	if err := (Effect{ListsOnField: "property_id"}).validate("x"); err == nil {
		t.Fatal("ListsOnField without Lists validated")
	}
	if err := (Effect{ListsOnCreateDelete: true}).validate("x"); err == nil {
		t.Fatal("ListsOnCreateDelete without Lists validated")
	}
	if err := (Effect{Lists: []List{ListCounts}, ListsOnCreateDelete: true, ListsOnField: "x"}).validate("x"); err == nil {
		t.Fatal("ListsOnCreateDelete with ListsOnField validated")
	}
	if err := (Effect{Entity: "x", Lists: []List{ListCounts}, ListsOnCreateDelete: true}).validate("x"); err != nil {
		t.Fatalf("ListsOnCreateDelete with Lists failed: %v", err)
	}
}

// TestGraphRowsInReplyTables pins which tables reply with their graph rows.
func TestGraphRowsInReplyTables(t *testing.T) {
	var got []string
	for table, eff := range registry {
		if eff.GraphRowsInReply {
			got = append(got, table)
		}
	}
	slices.Sort(got)
	want := []string{"date_values", "depiction_values", "name_values", "observations"}
	if !slices.Equal(got, want) {
		t.Fatalf("GraphRowsInReply tables = %v, want %v", got, want)
	}
}

// TestGraphRowsInReplyValidate pins that the flag needs an EvidenceGraph on an
// audited entry.
func TestGraphRowsInReplyValidate(t *testing.T) {
	cases := []struct {
		name    string
		eff     Effect
		wantErr bool
	}{
		{"without EvidenceGraph", Effect{GraphRowsInReply: true}, true},
		{"on an Unaudited entry", Effect{Unaudited: true, GraphRowsInReply: true}, true},
		{"with EvidenceGraph", Effect{Entity: "observation", GraphRowsInReply: true, EvidenceGraph: observationGraph}, false},
	}
	for _, c := range cases {
		err := c.eff.validate("observations")
		if (err != nil) != c.wantErr {
			t.Errorf("%s: validate = %v, wantErr %v", c.name, err, c.wantErr)
		}
	}
}

// TestMetadataEffects checks the entries built from catalogmodel.MetadataTables:
// the owned fields, the scope's end, and that a partial literal's extras stay.
func TestMetadataEffects(t *testing.T) {
	searchSource := []SearchDoc{{Kind: catalogmodel.KindSource, Path: field("source_id")}}
	for _, e := range catalogmodel.MetadataTables {
		for _, table := range []string{e.Values, e.Layout} {
			eff, ok := registry[table]
			if !ok {
				t.Fatalf("no entry for %s", table)
			}
			if eff.Entity != table {
				t.Errorf("%s Entity = %q", table, eff.Entity)
			}
			if end, err := eff.SourceScope.check(table); err != nil || end != "sources" {
				t.Errorf("%s SourceScope ends at %q, %v; want sources", table, end, err)
			}
			isValues := table == e.Values
			if got := slices.Equal(eff.Lists, []List{ListMetadataFieldUsage}); got != isValues {
				t.Errorf("%s Lists = %v, want usage list %v", table, eff.Lists, isValues)
			}
			if eff.ListsOnCreateDelete != isValues {
				t.Errorf("%s ListsOnCreateDelete = %v, want %v", table, eff.ListsOnCreateDelete, isValues)
			}
			wantSearch := 0
			if len(e.Ups) == 0 {
				wantSearch = len(searchSource)
			}
			if len(eff.Search) != wantSearch {
				t.Errorf("%s Search = %v, want %d docs", table, eff.Search, wantSearch)
			}
			if wantSearch > 0 {
				if eff.Search[0].Kind != catalogmodel.KindSource {
					t.Errorf("%s Search[0].Kind = %q, want %q", table, eff.Search[0].Kind, catalogmodel.KindSource)
				}
				if end, err := eff.Search[0].Path.check(table); err != nil || end != "sources" {
					t.Errorf("%s Search[0] Path ends at %q, %v; want sources", table, end, err)
				}
			}
		}
	}

	list := catalogmodel.MetadataTables[:1]
	t.Run("partial literal keeps Search", func(t *testing.T) {
		reg := map[string]Effect{"source_metadata": {Search: searchSource}}
		metadataEffects(list, reg)
		if len(reg["source_metadata"].Search) != 1 || reg["source_metadata"].Entity != "source_metadata" {
			t.Fatalf("got %+v", reg["source_metadata"])
		}
	})
	t.Run("owned field panics", func(t *testing.T) {
		defer func() {
			if recover() == nil {
				t.Fatal("no panic")
			}
		}()
		metadataEffects(list, map[string]Effect{"source_metadata": {SourceScope: self()}})
	})
}

// TestUnauditedMayDeclareSearchOnly pins that an Unaudited entry carries
// Search and nothing else, and that its Search path is checked like any other.
func TestUnauditedMayDeclareSearchOnly(t *testing.T) {
	search := []SearchDoc{{Kind: catalogmodel.KindSource, Path: chain(field("source_file_id"), inbound("artifacts", "file_id"), field("source_id"))}}
	if err := (Effect{Unaudited: true, Search: search}).validate("file_derivatives"); err != nil {
		t.Fatalf("an Unaudited entry with Search: %v", err)
	}
	for name, e := range map[string]Effect{
		"Lists":       {Lists: []List{ListPropertyVocabulary}},
		"Reads":       {Reads: []ReadPath{{ReadCitations, self()}}},
		"Handles":     {Handles: self()},
		"Deleted":     {Deleted: onDelete(self())},
		"Structure":   {Structure: self()},
		"SourceScope": {SourceScope: self()},
		"HandleScope": {HandleScope: self()},
	} {
		e.Unaudited, e.Search = true, search
		if err := e.validate("x"); err == nil {
			t.Errorf("an Unaudited entry with %s validated", name)
		}
	}
	bad := Effect{Unaudited: true, Search: []SearchDoc{{Kind: catalogmodel.KindSource, Path: chain(field("source_file_id"), inbound("nope", "file_id"))}}}
	if err := bad.validate("file_derivatives"); err == nil {
		t.Error("an Unaudited Search path naming a missing edge validated")
	}
}

// TestSearchValidate pins that a search document's kind names a table and its
// path ends there.
func TestSearchValidate(t *testing.T) {
	for _, tc := range []struct {
		name  string
		table string
		doc   SearchDoc
		ok    bool
	}{
		{"a path that ends at its kind's table", "artifacts", SearchDoc{Kind: catalogmodel.KindSource, Path: field("source_id")}, true},
		{"a path that ends at another table", "artifacts", SearchDoc{Kind: catalogmodel.KindSource, Path: self()}, false},
		{"a kind's own table (projector not checked here: search-index-followups)", "artifacts", SearchDoc{Kind: catalogmodel.KindCitation, Path: inbound("citations", "artifact_id")}, true},
		{"a kind whose table the path does not reach", "artifacts", SearchDoc{Kind: catalogmodel.KindCitation, Path: field("source_id")}, false},
		{"a kind that names no table", "sources", SearchDoc{Kind: "nope", Path: self()}, false},
		{"no kind", "sources", SearchDoc{Path: self()}, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			err := (Effect{Unaudited: true, Search: []SearchDoc{tc.doc}}).validate(tc.table)
			if (err == nil) != tc.ok {
				t.Fatalf("validate = %v, want ok %v", err, tc.ok)
			}
		})
	}
}
