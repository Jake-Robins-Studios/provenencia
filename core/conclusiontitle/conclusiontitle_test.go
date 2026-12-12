package conclusiontitle

import (
	"bytes"
	"sync"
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

func TestKeptNamesText(t *testing.T) {
	tests := []struct {
		name  string
		names []string
		label string
		want  string
	}{
		{"first name", []string{"Acme", "Beta"}, "L", "Acme"},
		{"blank first name skipped", []string{" ", "Beta"}, "L", "Beta"},
		{"name trimmed", []string{"  Acme  "}, "", "Acme"},
		{"label fallback trimmed", []string{" "}, "  Working  ", "Working"},
		{"no names", nil, " Working ", "Working"},
		{"neither", []string{" "}, " ", ""},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := KeptNamesText(tt.names, tt.label); got != tt.want {
				t.Errorf("KeptNamesText(%q, %q) = %q, want %q", tt.names, tt.label, got, tt.want)
			}
		})
	}
}

func TestSortKeyConcurrent(t *testing.T) {
	titles := []string{"Montréal", "Montreal", "York", "yorke", "Åbo", "Zagreb"}
	want := make([][]byte, len(titles))
	for i, title := range titles {
		want[i] = SortKey(title)
	}
	var wg sync.WaitGroup
	for g := 0; g < 8; g++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for n := 0; n < 200; n++ {
				for i, title := range titles {
					if got := SortKey(title); !bytes.Equal(got, want[i]) {
						t.Errorf("SortKey(%q) differs under concurrency", title)
						return
					}
				}
			}
		}()
	}
	wg.Wait()
}
