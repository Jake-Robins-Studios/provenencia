package identity

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestReadJSONFileMissing(t *testing.T) {
	_, err := readJSONFile(filepath.Join(t.TempDir(), "nope.json"))
	if err != errFileNotFound {
		t.Fatalf("got %v", err)
	}
}

func TestWriteJSONFileRoundTripAndRemove(t *testing.T) {
	path := filepath.Join(t.TempDir(), "nested", "f.json")
	if err := writeJSONFile(path, map[string]string{"k": "v"}); err != nil {
		t.Fatal(err)
	}
	b, err := readJSONFile(path)
	if err != nil {
		t.Fatal(err)
	}
	if len(b) == 0 {
		t.Fatal("empty")
	}
	if err := removeJSONFile(path); err != nil {
		t.Fatal(err)
	}
	if _, err := readJSONFile(path); err != errFileNotFound {
		t.Fatalf("got %v", err)
	}
	if err := removeJSONFile(path); err != nil {
		t.Fatal(err)
	}
	info, err := os.Stat(filepath.Dir(path))
	if err != nil {
		t.Fatal(err)
	}
	if !info.IsDir() {
		t.Fatal("dir")
	}
}

// A save replaces the file instead of writing into it, so a cut-off write
// never leaves a half file under the real name.
func TestWriteJSONFileReplacesTheFile(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "f.json")
	if err := writeJSONFile(path, map[string]string{"k": "old"}); err != nil {
		t.Fatal(err)
	}
	old := filepath.Join(dir, "old-link")
	if err := os.Link(path, old); err != nil {
		t.Fatal(err)
	}
	if err := writeJSONFile(path, map[string]string{"k": "new"}); err != nil {
		t.Fatal(err)
	}
	b, err := os.ReadFile(old)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(b), "old") {
		t.Fatalf("old file was written into: %s", b)
	}
	b, err = os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(b), "new") {
		t.Fatalf("got %s", b)
	}
	info, err := os.Stat(path)
	if err != nil {
		t.Fatal(err)
	}
	if info.Mode().Perm() != 0o600 {
		t.Fatalf("mode %v", info.Mode().Perm())
	}
	ents, err := os.ReadDir(dir)
	if err != nil {
		t.Fatal(err)
	}
	if len(ents) != 2 {
		t.Fatalf("temp file left behind: %v", ents)
	}
}

// A load that lost the race to set the same damaged file aside still reads it as missing.
func TestSetAsideGoneFileIsNotFound(t *testing.T) {
	err := setAside(filepath.Join(t.TempDir(), "gone.json"), ErrNotFound)
	if !errors.Is(err, ErrNotFound) {
		t.Fatalf("got %v want %v", err, ErrNotFound)
	}
}
