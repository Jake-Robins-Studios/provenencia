package conclusionsummaries

import (
	"fmt"
	"reflect"

	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
)

func init() {
	graphcache.SetDisplayCheck(checkDisplay)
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

func checkPerson(g *graphcache.Graph, v vocab, id []byte, row Row) error {
	s, ok := row.(PersonSummary)
	if !ok {
		return fmt.Errorf("conclusionsummaries: stored row %x has type %T", id, row)
	}
	got, _, err := persons(g, [][]byte{id}, false, false, nil)
	if err != nil {
		return err
	}
	if len(got) != 1 || !reflect.DeepEqual(got[0], finishPerson(v, s)) {
		return fmt.Errorf("conclusionsummaries: stored person %x does not match a fresh row", id)
	}
	return nil
}

func checkEvent(g *graphcache.Graph, v vocab, id []byte, row Row) error {
	s, ok := row.(EventSummary)
	if !ok {
		return fmt.Errorf("conclusionsummaries: stored row %x has type %T", id, row)
	}
	got, _, err := events(g, [][]byte{id}, false, false, nil)
	if err != nil {
		return err
	}
	if len(got) != 1 || !reflect.DeepEqual(got[0], finishEvent(v, s)) {
		return fmt.Errorf("conclusionsummaries: stored event %x does not match a fresh row", id)
	}
	return nil
}

func checkPlace(g *graphcache.Graph, _ vocab, id []byte, row Row) error {
	stored, ok := row.(PlaceSummary)
	if !ok {
		return fmt.Errorf("conclusionsummaries: stored row %x has type %T", id, row)
	}
	got, _, err := places(g, [][]byte{id}, false, false, nil)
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
