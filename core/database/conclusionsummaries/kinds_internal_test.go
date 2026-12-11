package conclusionsummaries

import (
	"bytes"
	"maps"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey/vocabkeytest"
)

// TestReaderByKindIsBuilt holds readerByKind to the primary kinds that have a
// summaries layer.
func TestReaderByKindIsBuilt(t *testing.T) {
	got := slices.Sorted(maps.Keys(readerByKind))
	want := slices.Sorted(slices.Values(vocabkeytest.Built(vocabkeytest.LayerSummaries)))
	if !slices.Equal(got, want) {
		t.Fatalf("readerByKind kinds = %v, want Built(LayerSummaries) = %v", got, want)
	}
	for kind, r := range readerByKind {
		if r.read == nil || r.check == nil || r.list == nil {
			t.Errorf("readerByKind[%q] has a nil func", kind)
		}
		if r.kind != kind {
			t.Errorf("readerByKind[%q] reads rows of kind %q", kind, r.kind)
		}
	}
}

func TestWantAdd(t *testing.T) {
	id := bytes.Repeat([]byte{1}, 16)
	var w Want // the zero Want accepts Add
	w.Add(vocabkey.Person, id)
	if got := w.IDs(vocabkey.Person); len(got) != 1 || !bytes.Equal(got[0], id) {
		t.Fatalf("IDs(person) = %x, want %x", got, id)
	}
	w.Add(vocabkey.BridgeParticipation, id)
	w.Add(vocabkey.Person, id[:15])
	if got := w.IDs(vocabkey.Person); len(got) != 1 {
		t.Fatalf("a short id was kept: IDs(person) = %x", got)
	}
	if got := w.IDs(vocabkey.BridgeParticipation); len(got) != 0 {
		t.Fatalf("a kind with no reader was kept: %x", got)
	}
}
