package connectrules

import (
	"maps"
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey/vocabkeytest"
)

func TestProductMatrix(t *testing.T) {
	t.Cleanup(ResetForTest)

	endpoint, ok := Edge("participation", "person")
	if !ok || endpoint != "person" {
		t.Fatalf("participation/person %q %v", endpoint, ok)
	}
	endpoint, ok = Edge("relationship", "related_to")
	if !ok || endpoint != "person" {
		t.Fatalf("relationship/related_to %q %v", endpoint, ok)
	}
	if _, ok := Edge("participation", "role"); ok {
		t.Fatal("role is disambiguation, not an edge")
	}
	if !IsDisambiguation("participation", "role", vocabkey.OriginProvenencia) {
		t.Fatal("participation role")
	}
	if !IsDisambiguation("relationship", "relationship_type", vocabkey.OriginProvenencia) {
		t.Fatal("relationship_type")
	}
	if IsDisambiguation("location", "role", vocabkey.OriginProvenencia) {
		t.Fatal("location has no role")
	}
	if !IsConnectionFacet("participation", "person", vocabkey.OriginProvenencia) {
		t.Fatal("seeded edge")
	}
	if !IsConnectionFacet("participation", "role", vocabkey.OriginProvenencia) {
		t.Fatal("seeded role")
	}
	if IsConnectionFacet("participation", "person", "user") {
		t.Fatal("user-origin edge is not a connection facet")
	}
	if IsConnectionFacet("person", "role", vocabkey.OriginProvenencia) {
		t.Fatal("role on person is not a bridge facet")
	}
}

func TestPolicyLoopsAll(t *testing.T) {
	t.Cleanup(ResetForTest)

	for _, r := range All() {
		if r.Refuse {
			continue
		}
		for _, e := range r.Endpoints {
			if !IsConnectionFacet(r.BridgeTypeKey, e.PropertyKey, r.Origin) {
				t.Fatalf("endpoint %s on %s is not a facet", e.PropertyKey, r.BridgeTypeKey)
			}
			got, ok := Edge(r.BridgeTypeKey, e.PropertyKey)
			if !ok || got != e.TypeKey {
				t.Fatalf("Edge %s/%s = %q %v want %q", r.BridgeTypeKey, e.PropertyKey, got, ok, e.TypeKey)
			}
		}
		if !HasDisambiguation(r.Disambiguation) {
			continue
		}
		if !IsDisambiguation(r.BridgeTypeKey, r.Disambiguation, r.Origin) {
			t.Fatalf("disambiguation %s on %s", r.Disambiguation, r.BridgeTypeKey)
		}
		if !IsConnectionFacet(r.BridgeTypeKey, r.Disambiguation, r.Origin) {
			t.Fatalf("disambiguation facet %s on %s", r.Disambiguation, r.BridgeTypeKey)
		}
		if IsEdgePair(r.BridgeTypeKey, r.Disambiguation, r.Origin) {
			t.Fatalf("disambiguation %s must not be an edge", r.Disambiguation)
		}
	}
}

func TestRegisterPluginBridge(t *testing.T) {
	t.Cleanup(ResetForTest)

	const pluginOrigin = "plugin:test"
	Register(Bridge{
		Origin: pluginOrigin, BridgeTypeKey: "dna_match",
		Endpoints: []Endpoint{
			{PropertyKey: "person", TypeKey: "person"},
			{PropertyKey: "match", TypeKey: "person"},
		},
		Disambiguation: "confidence",
		Pairs:          [][2]string{{"person", "person"}},
	})

	got, ok := Edge("dna_match", "match")
	if !ok || got != "person" {
		t.Fatalf("plugin edge %q %v", got, ok)
	}
	if !IsDisambiguation("dna_match", "confidence", pluginOrigin) {
		t.Fatal("plugin disambiguation")
	}
	if !IsConnectionFacet("dna_match", "person", pluginOrigin) {
		t.Fatal("plugin facet")
	}
	if IsConnectionFacet("dna_match", "person", "user") {
		t.Fatal("user origin must not match plugin bridge")
	}
	if IsConnectionFacet("dna_match", "person", vocabkey.OriginProvenencia) {
		t.Fatal("provenencia origin must not match plugin bridge")
	}

	var saw bool
	for _, r := range All() {
		if r.BridgeTypeKey == "dna_match" && r.FromTypeKey == "person" && r.ToTypeKey == "person" && !r.Refuse {
			saw = true
			if r.Origin != pluginOrigin || r.Disambiguation != "confidence" {
				t.Fatalf("plugin rule %+v", r)
			}
		}
	}
	if !saw {
		t.Fatal("List/All missing plugin pair")
	}

	var lockedMatch, unlockedConf bool
	for _, b := range BridgeBindings() {
		if b.TypeKey != "dna_match" {
			continue
		}
		if b.PropertyKey == "match" && b.Locked {
			lockedMatch = true
		}
		if b.PropertyKey == "confidence" && !b.Locked {
			unlockedConf = true
		}
	}
	if !lockedMatch || !unlockedConf {
		t.Fatalf("derived bindings match=%v confidence=%v", lockedMatch, unlockedConf)
	}
}

// A bridge's endpoints are always locked; its qualifier is locked only on a
// product-origin bridge, so a plugin's qualifier stays editable.
func TestBridgeBindingsLockQualifierByOrigin(t *testing.T) {
	for _, tc := range []struct {
		origin        string
		qualifierLock bool
	}{
		{vocabkey.OriginProvenencia, true},
		{"plugin:test", false},
	} {
		t.Run(tc.origin, func(t *testing.T) {
			t.Cleanup(ResetForTest)
			Register(Bridge{
				Origin: tc.origin, BridgeTypeKey: "test_bond",
				Endpoints: []Endpoint{
					{PropertyKey: "first", TypeKey: "person"},
					{PropertyKey: "second", TypeKey: "person"},
				},
				Disambiguation: "bond_kind",
				Pairs:          [][2]string{{"person", "person"}},
			})
			got := map[string]bool{}
			for _, b := range BridgeBindings() {
				if b.TypeKey == "test_bond" {
					got[b.PropertyKey] = b.Locked
				}
			}
			want := map[string]bool{"first": true, "second": true, "bond_kind": tc.qualifierLock}
			if len(got) != len(want) {
				t.Fatalf("bindings %v, want %v", got, want)
			}
			for key, locked := range want {
				if got[key] != locked {
					t.Errorf("%s locked = %v, want %v", key, got[key], locked)
				}
			}
		})
	}
}

func TestBridgeAuthoredOnce(t *testing.T) {
	t.Cleanup(ResetForTest)

	bs := Bridges()
	if len(bs) != 6 {
		t.Fatalf("want 6 product bridges, got %d", len(bs))
	}
	var participationPairs int
	for _, r := range All() {
		if r.BridgeTypeKey == "participation" && !r.Refuse {
			participationPairs++
		}
	}
	if participationPairs != 2 {
		t.Fatalf("participation should expand to 2 directed pairs, got %d", participationPairs)
	}
}

func TestOrganizationBridges(t *testing.T) {
	t.Cleanup(ResetForTest)

	for _, c := range []struct {
		from, to, bridge, disambiguation string
		refuse                           bool
	}{
		{"person", "organization", "organization_membership", DisambiguationMembershipRole, false},
		{"organization", "person", "organization_membership", DisambiguationMembershipRole, false},
		{"organization", "event", "organization_participation", DisambiguationNone, false},
		{"event", "organization", "organization_participation", DisambiguationNone, false},
		{"organization", "place", "", "", true},
		{"place", "organization", "", "", true},
		{"organization", "organization", "", "", true},
		{"person", "event", "participation", DisambiguationRole, false},
	} {
		t.Run(c.from+" to "+c.to, func(t *testing.T) {
			var got *Rule
			for _, r := range All() {
				if r.FromTypeKey == c.from && r.ToTypeKey == c.to {
					got = &r
					break
				}
			}
			switch {
			case c.from == "organization" && c.to == "organization":
				if got != nil {
					t.Fatalf("organization to organization has a rule: %+v", *got)
				}
			case got == nil:
				t.Fatalf("no rule for %s to %s", c.from, c.to)
			case got.Refuse != c.refuse || got.BridgeTypeKey != c.bridge || got.Disambiguation != c.disambiguation:
				t.Fatalf("rule = %+v", *got)
			}
		})
	}
	if end, ok := Edge("organization_membership", "organization"); !ok || end != vocabkey.Organization {
		t.Fatalf("Edge(organization_membership, organization) = %q, %v", end, ok)
	}
}

func TestBridgeOriginKey(t *testing.T) {
	for _, c := range []struct{ origin, want string }{
		{"", vocabkey.OriginProvenencia},
		{" plugin ", "plugin"},
		{"x", "x"},
	} {
		if got := (Bridge{Origin: c.origin}).OriginKey(); got != c.want {
			t.Errorf("Origin %q: OriginKey %q, want %q", c.origin, got, c.want)
		}
	}
}

// TestBridgeEndpointsAreBuilt holds the kinds the product bridges' endpoints
// point at to the primary kinds the connect layer is built for: a kind no
// endpoint names can never be connected, so it is Unbuilt for LayerConnect.
func TestBridgeEndpointsAreBuilt(t *testing.T) {
	ends := map[string]bool{}
	for _, b := range productBridges {
		for _, e := range b.Endpoints {
			ends[e.TypeKey] = true
		}
	}
	got := slices.Sorted(maps.Keys(ends))
	want := slices.Sorted(slices.Values(vocabkeytest.Built(vocabkeytest.LayerConnect)))
	if !slices.Equal(got, want) {
		t.Fatalf("productBridges endpoint kinds = %v, want Built(LayerConnect) = %v", got, want)
	}
}
