package promotealign

import (
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/grapheventtitles"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	"github.com/Jake-Robins-Studios/provenencia/core/graphalign"
)

// TitledByRef says which targets of one row would leave a handle titled by its
// ref, so Promote offers a research label there: New, when the row's Subject
// does not name the handle it mints, and each handle the row can join that has
// no name or label and that the Subject would not name.
type TitledByRef struct {
	New     bool
	Handles [][]byte
}

// TitledByRefRows computes TitledByRef for each non-anchor row of prop, by
// Subject id. s holds the summaries of every handle the rows name (their
// placed handle and alternatives). A Subject the graph does not hold, and an
// anchor (a Subject with an accepted claim), has no entry. The title rule is
// the engine's: a Subject names its handle by grapheventtitles.NamedSubjects,
// a handle by its kind's title Property or its research label.
func TitledByRefRows(c *database.Catalog, graphID []byte, prop graphalign.Proposal, s conclusionsummaries.Summaries) (map[string]TitledByRef, error) {
	eg, err := graphfill.EvidenceGraph(c.Graph(), graphID)
	if err != nil {
		return nil, err
	}
	vocab, err := c.Graph().Vocabulary()
	if err != nil {
		return nil, err
	}
	named := grapheventtitles.NamedSubjects(eg, vocab)
	anchors := make(map[string]bool, len(eg.Members))
	for _, m := range eg.Members {
		anchors[string(m.SubjectID)] = true
	}
	out := make(map[string]TitledByRef, len(prop.Rows))
	for _, r := range prop.Rows {
		sid := string(r.SubjectID)
		titles, known := named[sid]
		if !known || anchors[sid] {
			continue
		}
		var t TitledByRef
		if !titles {
			t.New = true
			t.Handles = refTitledHandles(r, s)
		}
		out[sid] = t
	}
	return out, nil
}

// refTitledHandles is the handles a row can end on (its placed or fixed handle
// and its alternatives) whose summary is titled by its ref, once each.
func refTitledHandles(r graphalign.Row, s conclusionsummaries.Summaries) [][]byte {
	var out [][]byte
	seen := map[string]bool{}
	for _, id := range r.HandleIDs() {
		if len(id) != 16 || seen[string(id)] {
			continue
		}
		seen[string(id)] = true
		if row, ok := s.Row(r.Kind, id); ok && !namedOrLabelled(row) {
			out = append(out, id)
		}
	}
	return out
}

// namedOrLabelled says whether a handle has its kind's title Property or a
// research label. For a Person, Place or Organization that is its title source
// short of the ref. An Event's title composed from its type, people or place
// does not count: only its event name names it (user, 2026-12-05).
func namedOrLabelled(row conclusionsummaries.Row) bool {
	if e, ok := row.(conclusionsummaries.EventSummary); ok {
		return conclusiontitle.Choose(e.EventName != "", e.Entity.Label) != conclusiontitle.SourceRef
	}
	return row.TitleSource() != conclusiontitle.SourceRef
}
