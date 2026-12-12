package handlers

import "testing"

// assertWireCovers holds a value-to-wire mapping to its list of values: every
// value has a wire value that is not the unspecified one, and, when distinct,
// no two values share one.
func assertWireCovers[K, W comparable](t *testing.T, values []K, wire func(K) W, unspecified W, distinct bool) {
	t.Helper()
	seen := map[W]K{}
	for _, v := range values {
		w := wire(v)
		if w == unspecified {
			t.Errorf("%v has no wire value", v)
			continue
		}
		if other, dup := seen[w]; distinct && dup {
			t.Errorf("%v and %v share wire value %v", other, v, w)
		}
		seen[w] = v
	}
}
