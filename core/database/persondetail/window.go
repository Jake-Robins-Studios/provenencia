package persondetail

import (
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/hops"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
)

// aboutUnits is how far an ABT date widens each side when a window is tested:
// every date is read at its widest.
func aboutUnits() int { return matchregistry.Default().Value.Dates.AboutUnits }

// membershipWindow is the days a membership of d reaches, for a person with
// summary me: d's days (DatingWindow, each date read at its widest), then a
// side where d is open, or where the window has no bound, takes the person's
// life: its low from the birth date, its high from the death date. With neither
// date that side stays open. An undated membership is the person's whole life.
// Contradictory life dates give an empty window, which overlaps nothing.
func membershipWindow(d valuecompare.Dating, me conclusionsummaries.PersonSummary) valuecompare.Window {
	units := aboutUnits()
	w, ok := conclusionsummaries.DatingWindow(d, units)
	if !ok {
		w = valuecompare.Always()
		d = valuecompare.Dating{}
	}
	if d.OpenLow {
		w.Lo = nil
	}
	if d.OpenHigh {
		w.Hi = nil
	}
	if w.Lo == nil {
		if b, ok := lifeWindow(me.Birth.Date, units); ok {
			w.Lo = b.Lo
		}
	}
	if w.Hi == nil {
		if e, ok := lifeWindow(me.Death.Date, units); ok {
			w.Hi = e.Hi
		}
	}
	return w
}

// lifeWindow is the days of a birth or death date, read as an occurrence.
func lifeWindow(date *datevalue.Value, units int) (valuecompare.Window, bool) {
	if date == nil {
		return valuecompare.Window{}, false
	}
	return conclusionsummaries.DatingWindow(valuecompare.Dating{Kind: valuecompare.DatingOccurrence, Low: date}, units)
}

// canonicalLinks follows hop from one node and keeps the links whose
// association is canonical of assocType and whose neighbor is canonical of
// neighborType. It loads the associations and neighbors in one read, and
// records them on in whether or not it keeps them.
func canonicalLinks(in *graphcache.PageInputs, from []byte, hop hops.Hop, assocType, neighborType []byte) ([]graphcache.Link, error) {
	links, err := in.Follow(from, hop)
	if err != nil {
		return nil, err
	}
	ids := make([][]byte, 0, 2*len(links))
	for _, l := range links {
		ids = append(ids, l.Association, l.Neighbor)
	}
	if err := in.Nodes(database.UniqueBlobIDs(ids)); err != nil {
		return nil, err
	}
	var kept []graphcache.Link
	for _, l := range links {
		a, _ := in.Cached(l.Association)
		n, _ := in.Cached(l.Neighbor)
		if a == nil || n == nil || !a.Canonical(assocType) || !n.Canonical(neighborType) {
			continue
		}
		kept = append(kept, l)
	}
	return kept, nil
}
