// Package vocabkeytest lets each layer's per-kind table be guarded against the
// one declared list of primary kinds, vocabkey.PrimaryKinds.
package vocabkeytest

import (
	"slices"

	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Layers that hold a table keyed by primary kind.
const (
	LayerLocation  = "location"  // workspacelocation.sectionByKind
	LayerSummaries = "summaries" // conclusionsummaries.readerByKind
	LayerSearch    = "search"    // searchindex.matcherByKind, core/search handles
	LayerWire      = "wire"      // handlers.summaryByKind
	LayerMatch     = "match"     // matchregistry.Subject.Weights
	LayerShortlist = "shortlist" // matchregistry's shortlist.Rules Words and Dated
	LayerConnect   = "connect"   // connectrules.productBridges endpoints
)

// Unbuilt lists, by primary kind, the layers that have no entry for it yet. A
// PR that builds a layer for a kind adds the entry and removes the layer here.
var Unbuilt = map[string][]string{}

// Built returns the primary kinds that layer has an entry for, in
// vocabkey.PrimaryKinds order: every primary kind except those Unbuilt names
// for layer.
func Built(layer string) []string {
	var kinds []string
	for _, k := range vocabkey.PrimaryKinds() {
		if !slices.Contains(Unbuilt[k], layer) {
			kinds = append(kinds, k)
		}
	}
	return kinds
}
