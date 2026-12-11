package conclusionsummaries

import (
	"fmt"
	"reflect"

	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
)

func init() {
	graphcache.SetSummaryChecks(checkDisplay, checkLabels)
}

// checkLabels compares the stored label map with the projection of the
// vocabulary Verify just compared with the catalog.
func checkLabels(_ *graphcache.Graph, v graphcache.Vocabulary, stored any) error {
	got, ok := stored.(vocab)
	if !ok {
		return fmt.Errorf("conclusionsummaries: stored labels have type %T", stored)
	}
	if !reflect.DeepEqual(got, labelsOf(v)) {
		return fmt.Errorf("conclusionsummaries: stored labels differ from the catalog's")
	}
	return nil
}

func checkDisplay(g *graphcache.Graph, id []byte, stored any) error {
	v, err := vocabulary(g)
	if err != nil {
		return err
	}
	row, ok := stored.(Row)
	if !ok {
		return fmt.Errorf("conclusionsummaries: stored row %x has type %T", id, stored)
	}
	reader, ok := readerByKind[row.PrimaryKind()]
	if !ok {
		return fmt.Errorf("conclusionsummaries: stored row %x has type %T", id, stored)
	}
	return reader.check(g, v, id, row)
}

// checkFinished is the check of a kind whose stored row is the unfinished
// shell: a fresh row must equal the stored one once finish has filled its
// read-time labels.
func checkFinished[H Row](finish func(vocab, H) H) func(kindRead[H]) checkFunc {
	return func(read kindRead[H]) checkFunc {
		return func(g *graphcache.Graph, v vocab, id []byte, row Row) error {
			stored, ok := row.(H)
			if !ok {
				return fmt.Errorf("conclusionsummaries: stored row %x has type %T", id, row)
			}
			got, _, err := read(g, [][]byte{id}, false, false, nil)
			if err != nil {
				return err
			}
			if len(got) != 1 || !reflect.DeepEqual(got[0], finish(v, stored)) {
				return fmt.Errorf("conclusionsummaries: stored %s %x does not match a fresh row", row.PrimaryKind(), id)
			}
			return nil
		}
	}
}

// checkPlace is the check of a Place: a fresh row must equal the stored one but
// for its parents, which a stored row does not hold.
func checkPlace(read kindRead[PlaceSummary]) checkFunc {
	return func(g *graphcache.Graph, _ vocab, id []byte, row Row) error {
		stored, ok := row.(PlaceSummary)
		if !ok {
			return fmt.Errorf("conclusionsummaries: stored row %x has type %T", id, row)
		}
		got, _, err := read(g, [][]byte{id}, false, false, nil)
		if err != nil {
			return err
		}
		if len(got) != 1 {
			return fmt.Errorf("conclusionsummaries: stored place %x is missing", id)
		}
		fresh := got[0]
		fresh.Parents, fresh.ParentsAreCandidates = nil, false
		stored.Parents, stored.ParentsAreCandidates = nil, false
		if !reflect.DeepEqual(fresh, stored) {
			return fmt.Errorf("conclusionsummaries: stored place %x does not match a fresh row", id)
		}
		return nil
	}
}
