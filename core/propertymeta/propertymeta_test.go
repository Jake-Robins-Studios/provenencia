package propertymeta_test

import (
	"reflect"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
)

func TestCardinalityOrSingle(t *testing.T) {
	for _, tc := range []struct{ in, want string }{
		{"", propertymeta.CardinalitySingle},
		{propertymeta.CardinalitySingle, propertymeta.CardinalitySingle},
		{propertymeta.CardinalityMultiple, propertymeta.CardinalityMultiple},
	} {
		got := propertymeta.Meta{Cardinality: tc.in}.CardinalityOrSingle()
		if got != tc.want {
			t.Errorf("%q: got %q, want %q", tc.in, got, tc.want)
		}
	}
}

func TestTypes(t *testing.T) {
	want := []string{"text", "integer", "date", "name", "subject", "term", "depiction", "boolean"}
	got := propertymeta.ValueTypes()
	if len(got) != len(want) {
		t.Fatalf("ValueTypes() = %v, want %v", got, want)
	}
	seen := map[string]bool{}
	for i, vt := range got {
		if vt != want[i] {
			t.Errorf("ValueTypes()[%d] = %q, want %q", i, vt, want[i])
		}
		if seen[vt] {
			t.Errorf("duplicate value type %q", vt)
		}
		seen[vt] = true
	}
	flags := []struct {
		valueType           string
		researcherCreatable bool
		singleOnly          bool
		negatable           bool
	}{
		{"text", true, false, true},
		{"integer", true, false, true},
		{"date", true, false, true},
		{"name", true, false, true},
		{"subject", true, false, true},
		{"term", false, false, true},
		{"depiction", false, false, true},
		{"boolean", true, true, false},
	}
	if len(flags) != len(want) {
		t.Fatalf("flags table has %d rows, want %d", len(flags), len(want))
	}
	for _, f := range flags {
		r, ok := propertymeta.Rule(f.valueType)
		if !ok || r.ResearcherCreatable != f.researcherCreatable || r.SingleOnly != f.singleOnly || r.Negatable != f.negatable {
			t.Errorf("Rule(%s) = %+v, %v; want creatable %v, single-only %v, negatable %v", f.valueType, r, ok, f.researcherCreatable, f.singleOnly, f.negatable)
		}
	}
	if _, ok := propertymeta.Rule("nope"); ok {
		t.Error("Rule(nope) found")
	}
}

func TestStoredSlotsEqual(t *testing.T) {
	var zero propertymeta.StoredSlots
	if !zero.Equal(propertymeta.StoredSlots{}) {
		t.Error("zero against zero is not equal")
	}
	typ := reflect.TypeOf(zero)
	for i := 0; i < typ.NumField(); i++ {
		name := typ.Field(i).Name
		var set propertymeta.StoredSlots
		reflect.ValueOf(&set).Elem().Field(i).Set(reflect.ValueOf([]byte{1}))
		if set.Equal(zero) || zero.Equal(set) {
			t.Errorf("StoredSlots.Equal ignores %s", name)
		}
		var empty propertymeta.StoredSlots
		reflect.ValueOf(&empty).Elem().Field(i).Set(reflect.ValueOf([]byte{}))
		if !empty.Equal(zero) {
			t.Errorf("StoredSlots.Equal tells nil from empty in %s", name)
		}
	}
}

func TestCarries(t *testing.T) {
	full := propertymeta.Slots{
		TermID:    []byte{1},
		EntityID:  []byte{2},
		Date:      &datevalue.Value{},
		Name:      &namevalue.Value{},
		Depiction: &depictionvalue.Value{},
	}
	scalar := propertymeta.Scalar{HasText: true, HasInteger: true, HasBoolean: true}
	for _, vt := range propertymeta.ValueTypes() {
		if propertymeta.Carries(vt, propertymeta.Scalar{}, propertymeta.Slots{}) {
			t.Errorf("Carries(%q) is true for an empty value", vt)
		}
		if !propertymeta.Carries(vt, scalar, full) {
			t.Errorf("Carries(%q) is false for a full value", vt)
		}
	}
	if propertymeta.Carries("nope", scalar, full) {
		t.Error("Carries(nope) is true")
	}
}
