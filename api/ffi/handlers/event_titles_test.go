package handlers

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
)

func TestTitleSourceWireCoversSources(t *testing.T) {
	seen := map[engine.ConclusionTitleSource]conclusiontitle.Source{}
	for _, src := range conclusiontitle.Sources() {
		wire, ok := titleSourceWire[src]
		if !ok || wire == engine.ConclusionTitleSource_CONCLUSION_TITLE_SOURCE_UNSPECIFIED {
			t.Errorf("source %q has no wire value", src)
			continue
		}
		if other, dup := seen[wire]; dup {
			t.Errorf("sources %q and %q share wire value %v", other, src, wire)
		}
		seen[wire] = src
	}
}
