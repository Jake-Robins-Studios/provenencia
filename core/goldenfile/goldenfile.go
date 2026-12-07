// Package goldenfile pins a testdata file that Go writes and another test (Swift's, through
// repoFileURL(_:)) reads.
package goldenfile

import (
	"encoding/json"
	"os"
	"reflect"
	"testing"
)

// JSON fails t unless the JSON file at path decodes to want. The failure prints the text the
// file should hold, so it can be pasted as the file.
func JSON[T any](t testing.TB, path string, want T) {
	t.Helper()
	raw, err := os.ReadFile(path)
	var got T
	if err == nil {
		err = json.Unmarshal(raw, &got)
	}
	if err != nil || !reflect.DeepEqual(got, want) {
		wantJSON, _ := json.MarshalIndent(want, "", "  ")
		t.Fatalf("%s (%v) is not what Go writes; it should be:\n%s\n", path, err, wantJSON)
	}
}
