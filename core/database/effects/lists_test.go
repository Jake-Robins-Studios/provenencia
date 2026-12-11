package effects_test

import (
	"reflect"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
)

// TestResolveLists pins which catalog-wide lists a batch reports: each list
// once, in the order of effects.Lists, and an Observation update only when it
// writes property_id.
func TestResolveLists(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = tx.Rollback() }()

	id := func(b byte) []byte { return []byte{b, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15} }
	sourceType := rowchange.Created("source_type", id(1), map[string]any{"label": "Book"})
	metadataField := rowchange.Created("metadata_field", id(9), map[string]any{"label": "Volume"})
	property := rowchange.Created("property", id(10), map[string]any{"label": "Trade"})
	propertyTerm := rowchange.Created("property_term", id(11), map[string]any{"label": "Cooper", "property_id": id(10)})
	binding := rowchange.Created("subject_type_property", id(12), map[string]any{"property_id": id(10)})
	graph := rowchange.Created("evidence_graph", id(2), map[string]any{"source_id": id(3)})
	obs := func(action string, fields map[string]rowchange.FieldDiff) rowchange.Change {
		return rowchange.Change{EntityType: "observation", EntityID: id(4), Action: action, Fields: fields}
	}
	source := func(action string, fields map[string]rowchange.FieldDiff) rowchange.Change {
		return rowchange.Change{EntityType: "source", EntityID: id(7), Action: action, Fields: fields}
	}
	entity := func(action string, fields map[string]rowchange.FieldDiff) rowchange.Change {
		return rowchange.Change{EntityType: "canonical_entity", EntityID: id(8), Action: action, Fields: fields}
	}
	title := map[string]rowchange.FieldDiff{"title": {Old: "a", New: "b"}}
	preferred := map[string]rowchange.FieldDiff{"preferred_likeness_observation_id": {Old: id(5), New: id(6)}}
	merged := map[string]rowchange.FieldDiff{"merged_into_id": {Old: nil, New: id(6)}}
	text := map[string]rowchange.FieldDiff{"value_text": {Old: "a", New: "b"}}
	prop := map[string]rowchange.FieldDiff{"property_id": {Old: id(5), New: id(6)}}
	sourceTypeChange := map[string]rowchange.FieldDiff{"source_type_id": {Old: id(3), New: id(4)}}

	value := map[string]rowchange.FieldDiff{"value": {Old: "a", New: "b"}}
	held := func(entityType string, b byte, action string, fields map[string]rowchange.FieldDiff) rowchange.Change {
		return rowchange.Change{EntityType: entityType, EntityID: id(b), Action: action, Fields: fields}
	}

	tests := []struct {
		name    string
		changes []rowchange.Change
		want    []effects.List
	}{
		{"name alias table members", []rowchange.Change{held("name_alias_table", 30, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{"members": {Old: nil, New: "plugh"}})},
			[]effects.List{effects.ListNameRules}},
		{"name format profile create", []rowchange.Change{rowchange.Created("name_format_profile", id(30), map[string]any{"label": "Western"})},
			[]effects.List{effects.ListNameRules}},
		{"name format profile then source type", []rowchange.Change{rowchange.Created("name_format_profile", id(30), map[string]any{"label": "Western"}), sourceType},
			[]effects.List{effects.ListSourceVocabulary, effects.ListNameRules}},
		{"graph then source vocabulary", []rowchange.Change{graph, sourceType},
			[]effects.List{effects.ListSourceVocabulary}},
		{"repeated change adds one key", []rowchange.Change{sourceType, sourceType},
			[]effects.List{effects.ListSourceVocabulary}},
		{"source type delete", []rowchange.Change{rowchange.Deleted("source_type", id(1), map[string]any{"label": "Book"})},
			[]effects.List{effects.ListMetadataFieldUsage}},
		{"source type label edit", []rowchange.Change{held("source_type", 1, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{"label": {Old: "a", New: "b"}})},
			[]effects.List{effects.ListSourceVocabulary}},
		{"metadata field", []rowchange.Change{metadataField},
			[]effects.List{effects.ListSourceVocabulary}},
		{"property", []rowchange.Change{property},
			[]effects.List{effects.ListPropertyVocabulary}},
		{"property term", []rowchange.Change{propertyTerm},
			[]effects.List{effects.ListPropertyVocabulary, effects.ListPropertyUsage}},
		{"binding", []rowchange.Change{binding},
			[]effects.List{effects.ListPropertyVocabulary}},
		{"both families keep list order", []rowchange.Change{property, sourceType},
			[]effects.List{effects.ListSourceVocabulary, effects.ListPropertyVocabulary}},
		{"observation text edit", []rowchange.Change{obs(rowchange.ActionUpdate, text)}, nil},
		{"observation property edit", []rowchange.Change{obs(rowchange.ActionUpdate, prop)},
			[]effects.List{effects.ListPropertyUsage}},
		{"observation delete", []rowchange.Change{obs(rowchange.ActionDelete, text)},
			[]effects.List{effects.ListPropertyUsage}},
		{"observation create", []rowchange.Change{obs(rowchange.ActionCreate, text)},
			[]effects.List{effects.ListPropertyUsage}},
		{"subject create", []rowchange.Change{held("subject", 13, rowchange.ActionCreate, text)}, nil},
		{"property term delete", []rowchange.Change{held("property_term", 11, rowchange.ActionDelete, value)},
			[]effects.List{effects.ListPropertyVocabulary, effects.ListPropertyUsage}},
		{"property term label edit", []rowchange.Change{held("property_term", 11, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{"label": {Old: "a", New: "b"}})},
			[]effects.List{effects.ListPropertyVocabulary, effects.ListPropertyUsage}},
		{"source type citation_full edit", []rowchange.Change{held("source_type", 1, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{"citation_full": {Old: "a", New: "b"}})},
			[]effects.List{effects.ListMetadataFieldUsage}},
		{"source type label and citation_short edit", []rowchange.Change{held("source_type", 1, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{
			"label": {Old: "a", New: "b"}, "citation_short": {Old: "a", New: "b"}})},
			[]effects.List{effects.ListSourceVocabulary, effects.ListMetadataFieldUsage}},
		{"source type description edit", []rowchange.Change{held("source_type", 1, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{"description": {Old: "a", New: "b"}})},
			[]effects.List{effects.ListSourceVocabulary}},
		{"source type icon edit", []rowchange.Change{held("source_type", 1, rowchange.ActionUpdate, map[string]rowchange.FieldDiff{"icon_key": {Old: "a", New: "b"}})},
			[]effects.List{effects.ListSourceVocabulary}},
		{"source type create with a format", []rowchange.Change{rowchange.Created("source_type", id(1), map[string]any{"label": "Book", "citation_full": "x"})},
			[]effects.List{effects.ListSourceVocabulary, effects.ListMetadataFieldUsage}},
		{"source type create with no format", []rowchange.Change{sourceType},
			[]effects.List{effects.ListSourceVocabulary}},
		{"source type delete with a format", []rowchange.Change{rowchange.Deleted("source_type", id(1), map[string]any{"label": "Book", "citation_full": "x"})},
			[]effects.List{effects.ListMetadataFieldUsage}},
		{"artifact metadata create", []rowchange.Change{rowchange.Created("artifact_metadata", id(20), map[string]any{"value": "a"})},
			[]effects.List{effects.ListMetadataFieldUsage}},
		{"graph metadata delete", []rowchange.Change{rowchange.Deleted("evidence_graph_metadata", id(21), map[string]any{"value": "a"})},
			[]effects.List{effects.ListMetadataFieldUsage}},
		{"source metadata create", []rowchange.Change{rowchange.Created("source_metadata", id(22), map[string]any{"value": "a"})},
			[]effects.List{effects.ListMetadataFieldUsage}},
		{"artifact metadata value edit", []rowchange.Change{held("artifact_metadata", 20, rowchange.ActionUpdate, value)}, nil},
		{"graph metadata value edit", []rowchange.Change{held("evidence_graph_metadata", 21, rowchange.ActionUpdate, value)}, nil},
		{"source metadata value edit", []rowchange.Change{held("source_metadata", 22, rowchange.ActionUpdate, value)}, nil},
		{"source create", []rowchange.Change{rowchange.Created("source", id(7), map[string]any{"title": "a"})},
			[]effects.List{effects.ListSourceTypeUsage, effects.ListCounts}},
		{"source title edit", []rowchange.Change{source(rowchange.ActionUpdate, title)}, nil},
		{"source delete", []rowchange.Change{rowchange.Deleted("source", id(7), map[string]any{"title": "a"})},
			[]effects.List{effects.ListSourceTypeUsage, effects.ListCounts}},
		{"source type change", []rowchange.Change{source(rowchange.ActionUpdate, sourceTypeChange)},
			[]effects.List{effects.ListSourceTypeUsage, effects.ListCounts}},
		{"handle create", []rowchange.Change{rowchange.Created("canonical_entity", id(8), map[string]any{"ref": "PER-1"})},
			[]effects.List{effects.ListCounts}},
		{"handle preferred picture edit", []rowchange.Change{entity(rowchange.ActionUpdate, preferred)}, nil},
		{"handle merge", []rowchange.Change{entity(rowchange.ActionUpdate, merged)},
			[]effects.List{effects.ListCounts}},
		{"source type then source keeps list order",
			[]rowchange.Change{rowchange.Created("source", id(7), map[string]any{"title": "a"}), sourceType},
			[]effects.List{effects.ListSourceVocabulary, effects.ListSourceTypeUsage, effects.ListCounts}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			set, err := effects.Resolve(tx, tt.changes)
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(set.Lists, tt.want) {
				t.Fatalf("Lists = %v, want %v", set.Lists, tt.want)
			}
			for _, l := range effects.Lists {
				want := false
				for _, w := range tt.want {
					want = want || w == l
				}
				if set.Has(l) != want {
					t.Errorf("Has(%s) = %v, want %v", l, set.Has(l), want)
				}
			}
		})
	}
}

// TestResolveRelabeled pins that a handle's label write, and only that write,
// reports the handle as relabeled.
func TestResolveRelabeled(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = tx.Rollback() }()

	id := []byte{8, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15}
	update := func(fields map[string]rowchange.FieldDiff) []rowchange.Change {
		return []rowchange.Change{{EntityType: "canonical_entity", EntityID: id, Action: rowchange.ActionUpdate, Fields: fields}}
	}
	label := map[string]rowchange.FieldDiff{"label": {Old: nil, New: "James's baptism?"}}
	preferred := map[string]rowchange.FieldDiff{"preferred_likeness_observation_id": {Old: id, New: nil}}
	for name, tt := range map[string]struct {
		changes []rowchange.Change
		want    [][]byte
	}{
		"a label write":    {update(label), [][]byte{id}},
		"another field":    {update(preferred), nil},
		"a handle created": {[]rowchange.Change{rowchange.Created("canonical_entity", id, map[string]any{"ref": "PER-1"})}, nil},
	} {
		t.Run(name, func(t *testing.T) {
			set, err := effects.Resolve(tx, tt.changes)
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(set.Relabeled, tt.want) {
				t.Fatalf("Relabeled = %v, want %v", set.Relabeled, tt.want)
			}
		})
	}
}
