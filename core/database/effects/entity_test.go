package effects

import "testing"

func TestEntityOf(t *testing.T) {
	tests := []struct {
		table  string
		entity string
		ok     bool
	}{
		{"date_values", "date_value", true},
		{"files", "file", true},
		{"nope", "", false},
	}
	for _, tt := range tests {
		t.Run(tt.table, func(t *testing.T) {
			entity, ok := EntityOf(tt.table)
			if entity != tt.entity || ok != tt.ok {
				t.Fatalf("EntityOf(%q) = %q, %v; want %q, %v", tt.table, entity, ok, tt.entity, tt.ok)
			}
		})
	}
}
