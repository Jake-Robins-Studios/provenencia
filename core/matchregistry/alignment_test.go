package matchregistry

import (
	"maps"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey/vocabkeytest"
)

// TestShortlistKeysAreBuilt holds the kinds in the shortlist's Words or Dated
// maps to the primary kinds the shortlist layer is built for: a kind in
// neither is never keyed, so it is Unbuilt for LayerShortlist.
func TestShortlistKeysAreBuilt(t *testing.T) {
	s := Default().Alignment.Shortlist
	keyed := map[string]bool{}
	for kind := range s.Words {
		keyed[string(kind)] = true
	}
	for kind := range s.Dated {
		keyed[string(kind)] = true
	}
	got := slices.Sorted(maps.Keys(keyed))
	want := slices.Sorted(slices.Values(vocabkeytest.Built(vocabkeytest.LayerShortlist)))
	if !slices.Equal(got, want) {
		t.Fatalf("shortlist Words and Dated kinds = %v, want Built(LayerShortlist) = %v", got, want)
	}
}
