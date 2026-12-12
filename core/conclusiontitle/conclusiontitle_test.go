package conclusiontitle

import (
	"bytes"
	"testing"
)

func TestChoose(t *testing.T) {
	tests := []struct {
		name  string
		named bool
		label string
		want  Source
	}{
		{"named", true, "x", SourceName},
		{"named without label", true, "", SourceName},
		{"label", false, "  Mother of James ", SourceLabel},
		{"blank label", false, " ", SourceRef},
		{"no label", false, "", SourceRef},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := Choose(tc.named, tc.label); got != tc.want {
				t.Errorf("Choose(%v, %q) = %q, want %q", tc.named, tc.label, got, tc.want)
			}
		})
	}
	if got := Label("  Mother of James "); got != "Mother of James" {
		t.Errorf("Label = %q", got)
	}
}

func TestSources(t *testing.T) {
	got := Sources()
	if len(got) != 3 || got[0] != SourceName || got[1] != SourceLabel || got[2] != SourceRef {
		t.Fatalf("Sources() = %v", got)
	}
	got[0] = "x"
	if Sources()[0] != SourceName {
		t.Fatal("Sources shares its backing slice between calls")
	}
}

func TestNames(t *testing.T) {
	tests := []struct {
		name    string
		hasName bool
		text    string
		want    bool
	}{
		{"name value", true, "", true},
		{"padded text", false, " x ", true},
		{"blank text", false, "  ", false},
		{"no text", false, "", false},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if got := Names(tc.hasName, tc.text); got != tc.want {
				t.Errorf("Names(%v, %q) = %v, want %v", tc.hasName, tc.text, got, tc.want)
			}
		})
	}
}

func TestSortKey(t *testing.T) {
	before := func(a, b string) bool { return bytes.Compare(SortKey(a), SortKey(b)) < 0 }
	if !before("acme", "Bolt") {
		t.Error("acme should sort before Bolt")
	}
	if !before("Émile", "Fox") {
		t.Error("Émile should sort before Fox")
	}
	if !bytes.Equal(SortKey("Montréal"), SortKey("montreal")) {
		t.Error("Montréal and montreal should share a key")
	}
}
