package effects

import (
	"slices"
	"sort"
	"testing"
)

// TestReadsDeclare pins which tables move each keyed read, that every read
// path ends at its key table, and that a bad entry does not validate.
func TestReadsDeclare(t *testing.T) {
	want := map[Read][]string{
		ReadCitations: {
			"citations", "date_values", "depiction_values", "name_values", "observations",
		},
		ReadCitationBoards: {
			"artifact_metadata", "artifacts", "citation_metadata", "citation_metadata_layout", "evidence_graph_metadata",
			"evidence_graphs", "source_metadata", "sources",
		},
		ReadEvidenceGraphProgress: {
			"identity_claims", "observations", "subjects",
		},
		ReadFieldBoards:   {"source_metadata_fields"},
		ReadPropertyTerms: {"property_terms"},
		ReadEvidenceGraphs: {
			"evidence_graph_artifacts", "evidence_graphs",
		},
		ReadSourceBoards:   {"source_metadata", "sources"},
		ReadSourceHoldings: {"artifacts", "evidence_graphs"},
		// The tables sources.loadRecords reads.
		ReadSourceRecords: {"artifacts", "date_values", "source_credibility_assessments", "sources"},
	}
	got := map[Read][]string{}
	for table, eff := range registry {
		for _, r := range eff.Reads {
			got[r.Read] = append(got[r.Read], table)
			end, err := r.Path.check(table)
			if err != nil {
				t.Errorf("%s %s: %v", table, r.Read, err)
			} else if end != r.Read.KeyTable() {
				t.Errorf("%s %s ends at %s, want %s", table, r.Read, end, r.Read.KeyTable())
			}
		}
	}
	for _, read := range Reads {
		if read.KeyTable() == "" {
			t.Errorf("%s has no key table", read)
		}
		sort.Strings(got[read])
		if !slices.Equal(got[read], want[read]) {
			t.Errorf("tables with %s = %v, want %v", read, got[read], want[read])
		}
	}
	if eff := registry["artifacts"]; !eff.EvidenceGraph.zero() || len(eff.Reads) != 3 ||
		eff.Reads[0].Read != ReadSourceRecords || eff.Reads[1].Read != ReadSourceHoldings ||
		eff.Reads[2].Read != ReadCitationBoards {
		t.Errorf("artifacts name graphs or reads: %+v", eff)
	}
	if err := (Effect{Reads: []ReadPath{{"nope", self()}}}).validate("x"); err == nil {
		t.Fatal("an undeclared read validated")
	}
	if err := (Effect{Reads: []ReadPath{{ReadCitations, Path{}}}}).validate("x"); err == nil {
		t.Fatal("a read with no path validated")
	}
	if err := (Effect{Reads: []ReadPath{{ReadEvidenceGraphs, self()}}}).validate("evidence_graphs"); err == nil {
		t.Fatal("a graph list read ending at evidence_graphs validated")
	}
	if err := (Effect{Unaudited: true, Reads: []ReadPath{{ReadCitations, self()}}}).validate("x"); err == nil {
		t.Fatal("an Unaudited entry with Reads validated")
	}
}
