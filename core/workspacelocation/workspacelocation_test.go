package workspacelocation

import (
	"maps"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey/vocabkeytest"
)

// TestSectionByKindIsBuilt holds sectionByKind to the primary kinds that have a
// location.
func TestSectionByKindIsBuilt(t *testing.T) {
	got := slices.Sorted(maps.Keys(sectionByKind))
	want := slices.Sorted(slices.Values(vocabkeytest.Built(vocabkeytest.LayerLocation)))
	if !slices.Equal(got, want) {
		t.Fatalf("sectionByKind kinds = %v, want Built(LayerLocation) = %v", got, want)
	}
	if section, ok := ConclusionSection("participation"); ok || section != "" {
		t.Fatalf("ConclusionSection(participation) = %q, %v", section, ok)
	}
}

func TestGraph(t *testing.T) {
	got := Graph("src-id", "graph-id", "SRC-1", "1881 Census")
	want := Location{
		Section: Sources, SourceID: "src-id", GraphID: "graph-id",
		SourceSurface: SurfaceGraph, Ref: "SRC-1",
		Title: "1881 Census", SourceTitle: "1881 Census",
	}
	if got != want {
		t.Fatalf("got %+v, want %+v", got, want)
	}
	if untitled := Graph("src-id", "graph-id", "SRC-1", ""); untitled.Title != "SRC-1" || untitled.SourceTitle != "" {
		t.Fatalf("untitled Source: %+v", untitled)
	}
}
