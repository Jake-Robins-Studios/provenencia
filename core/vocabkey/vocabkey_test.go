package vocabkey

import (
	"slices"
	"testing"
)

func TestGalleryKeys(t *testing.T) {
	want := []string{PropertyLikeness, PropertyEventPicture, PropertyPlacePicture}
	if got := GalleryKeys(); !slices.Equal(got, want) {
		t.Fatalf("GalleryKeys() = %v, want %v", got, want)
	}
}

func TestIsPrimaryType(t *testing.T) {
	tests := []struct {
		key, origin string
		want        bool
	}{
		{"person", "provenencia", true},
		{"event", "provenencia", true},
		{"place", "provenencia", true},
		{"person", "user", false},
		{"person", "plugin:x", false},
		{"participation", "provenencia", false},
		{"source", "provenencia", false},
		{"Person", "provenencia", false},
	}
	for _, tc := range tests {
		if got := IsPrimaryType(tc.key, tc.origin); got != tc.want {
			t.Errorf("IsPrimaryType(%q, %q) = %v, want %v", tc.key, tc.origin, got, tc.want)
		}
	}
}

func TestPrimaryKinds(t *testing.T) {
	got := PrimaryKinds()
	if want := []string{"person", "event", "place", "organization"}; !slices.Equal(got, want) {
		t.Fatalf("PrimaryKinds() = %v, want %v", got, want)
	}
	got[0] = "x"
	if PrimaryKinds()[0] != "person" {
		t.Fatal("PrimaryKinds shares its backing slice between calls")
	}
	for _, k := range PrimaryKinds() {
		if !IsPrimaryKind(k) {
			t.Errorf("IsPrimaryKind(%q) = false", k)
		}
	}
	if IsPrimaryKind("location") {
		t.Error("IsPrimaryKind(location) = true")
	}
}

func TestValidOrigin(t *testing.T) {
	tests := []struct {
		origin        string
		valid, plugin bool
	}{
		{"provenencia", true, false},
		{"user", true, false},
		{"plugin:dna", true, true},
		{"plugin:", false, false},
		{"", false, false},
		{"Provenencia", false, false},
		{"plugins:x", false, false},
	}
	for _, tc := range tests {
		if got := ValidOrigin(tc.origin); got != tc.valid {
			t.Errorf("ValidOrigin(%q) = %v, want %v", tc.origin, got, tc.valid)
		}
		if got := IsPluginOrigin(tc.origin); got != tc.plugin {
			t.Errorf("IsPluginOrigin(%q) = %v, want %v", tc.origin, got, tc.plugin)
		}
	}
}

func TestEditable(t *testing.T) {
	for origin, want := range map[string]bool{
		"user": true, "provenencia": true, "plugin:x": false, "": false, "other": false,
	} {
		if got := Editable(origin); got != want {
			t.Errorf("Editable(%q) = %v, want %v", origin, got, want)
		}
	}
}

func TestBridgeKeyString(t *testing.T) {
	tests := []struct {
		key  BridgeKey
		want string
	}{
		{BridgeKey{BridgeParticipation, "subject", PropertyPerson, EventBirth}, "participation·subject·person·birth"},
		{BridgeKey{Type: BridgeRelationship, Term: "spouse"}, "relationship·spouse"},
		{BridgeKey{Type: BridgeLocation, End: PropertyEvent}, "location·event"},
	}
	for _, tc := range tests {
		if got := tc.key.String(); got != tc.want {
			t.Errorf("%+v.String() = %q, want %q", tc.key, got, tc.want)
		}
	}
}

func TestCompareByOrder(t *testing.T) {
	order := []PropertyKey{"name", "likeness", "gender"}
	tests := []struct {
		a, b PropertyKey
		want int
	}{
		{"name", "likeness", -1},
		{"gender", "likeness", 1},
		{"name", "name", 0},
		{"gender", "alpha", -1},
		{"alpha", "gender", 1},
		{"alpha", "beta", -1},
		{"beta", "alpha", 1},
	}
	for _, tc := range tests {
		got := CompareByOrder(order, tc.a, tc.b)
		if (got < 0) != (tc.want < 0) || (got > 0) != (tc.want > 0) {
			t.Errorf("CompareByOrder(%q, %q) = %d, want sign %d", tc.a, tc.b, got, tc.want)
		}
	}
	if CompareByOrder(nil, "b", "a") <= 0 {
		t.Error("with no order, keys rank by key")
	}
}

func TestLevels(t *testing.T) {
	all := []Level{"source", "artifact", "graph", "citation"}
	if got := Levels(); !slices.Equal(got, all) {
		t.Fatalf("Levels() = %v, want %v", got, all)
	}
	if got, want := NearestFirst(), []Level{"citation", "graph", "artifact", "source"}; !slices.Equal(got, want) {
		t.Fatalf("NearestFirst() = %v, want %v", got, want)
	}
	Levels()[0] = "x"
	NearestFirst()[0] = "x"
	if NearestFirst()[0] != LevelCitation {
		t.Fatal("NearestFirst must return a fresh slice per call")
	}
	if Levels()[0] != LevelSource {
		t.Fatal("Levels must return a fresh slice per call")
	}
	tests := []struct {
		l     Level
		valid bool
	}{
		{"source", true},
		{"artifact", true},
		{"graph", true},
		{"citation", true},
		{"", false},
		{"Source", false},
		{" source", false},
		{"page", false},
	}
	for _, tc := range tests {
		if got := tc.l.Valid(); got != tc.valid {
			t.Errorf("Level(%q).Valid() = %v, want %v", tc.l, got, tc.valid)
		}
	}
}

func TestKindFactsArePrimaryKinds(t *testing.T) {
	want := map[string]PropertyKey{Person: PropertyName, Event: PropertyEventName, Place: PropertyToponym, Organization: PropertyOrganizationName}
	for _, k := range PrimaryKinds() {
		got, ok := TitleProperty(k)
		if !ok || got != want[k] {
			t.Errorf("TitleProperty(%q) = %q, %v, want %q", k, got, ok, want[k])
		}
	}
	if _, ok := TitleProperty("location"); ok {
		t.Error("TitleProperty(location) is declared")
	}
}

func TestIsTitleProperty(t *testing.T) {
	for _, kind := range PrimaryKinds() {
		key, _ := TitleProperty(kind)
		if !IsTitleProperty(string(key)) {
			t.Errorf("IsTitleProperty(%q) = false for kind %q", key, kind)
		}
	}
	for _, key := range []string{PropertyEventType, "no_such_key", ""} {
		if IsTitleProperty(key) {
			t.Errorf("IsTitleProperty(%q) = true", key)
		}
	}
}

func TestDatingKeysOf(t *testing.T) {
	both := DatingKeys{PropertyDate, PropertyStartDate, PropertyEndDate, PropertyAsOf}
	tests := []struct {
		kind string
		want DatingKeys
		ok   bool
	}{
		{Event, both, true},
		{BridgeOrganizationMembership, both, true},
		{Place, DatingKeys{"", PropertyStartDate, PropertyEndDate, PropertyAsOf}, true},
		{BridgePlaceRelationship, DatingKeys{"", PropertyStartDate, PropertyEndDate, ""}, true},
		{Person, DatingKeys{}, false},
	}
	for _, tc := range tests {
		got, ok := DatingKeysOf(tc.kind)
		if ok != tc.ok || got != tc.want {
			t.Errorf("DatingKeysOf(%q) = %+v, %v; want %+v, %v", tc.kind, got, ok, tc.want, tc.ok)
		}
	}
	if got := DatingKinds(); !slices.IsSorted(got) || len(got) != 4 {
		t.Errorf("DatingKinds() = %v, want four sorted kinds", got)
	}
}

func TestMustDatingKeysOf(t *testing.T) {
	for _, kind := range []string{Event, BridgeOrganizationMembership, Place} {
		want, ok := DatingKeysOf(kind)
		if !ok || MustDatingKeysOf(kind) != want {
			t.Errorf("MustDatingKeysOf(%q) = %+v, want the table's row %+v", kind, MustDatingKeysOf(kind), want)
		}
	}
	defer func() {
		if recover() == nil {
			t.Error("MustDatingKeysOf(Person) did not panic")
		}
	}()
	MustDatingKeysOf(Person)
}

func TestDatingKeysAll(t *testing.T) {
	got := MustDatingKeysOf(Event).All()
	want := []PropertyKey{PropertyDate, PropertyStartDate, PropertyEndDate, PropertyAsOf}
	if !slices.Equal(got, want) {
		t.Errorf("Event keys %v, want %v", got, want)
	}
	if got := MustDatingKeysOf(BridgePlaceRelationship).All(); !slices.Equal(got, []PropertyKey{PropertyStartDate, PropertyEndDate}) {
		t.Errorf("place link keys %v, want start and end only", got)
	}
}
