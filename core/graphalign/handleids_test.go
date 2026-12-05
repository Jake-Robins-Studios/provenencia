package graphalign

import (
	"bytes"
	"testing"
)

func TestRowHandleIDs(t *testing.T) {
	id := func(b byte) []byte { return bytes.Repeat([]byte{b}, 16) }
	r := Row{
		Target:       TargetHandle,
		Assessment:   AssessStrong,
		HandleID:     id(1),
		Alternatives: []Alternative{{HandleID: id(3)}, {HandleID: id(4)}},
	}
	want := [][]byte{id(1), id(1), id(3), id(4)}
	got := r.HandleIDs()
	if len(got) != len(want) {
		t.Fatalf("HandleIDs() = %x, want %x", got, want)
	}
	for i := range want {
		if !bytes.Equal(got[i], want[i]) {
			t.Fatalf("HandleIDs()[%d] = %x, want %x", i, got[i], want[i])
		}
	}
}
