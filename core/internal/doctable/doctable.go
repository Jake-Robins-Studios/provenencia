// Package doctable reads a section of a docs/ markdown file for the tests that
// hold a doc table to a registry. It is a test helper: a failed read fails the
// test.
package doctable

import (
	"os"
	"slices"
	"strings"
	"testing"
)

// Section returns the text under the "## <section>" heading of the file at
// path, up to the next "## " heading. It fails the test when the heading is
// missing or the section is empty.
func Section(t testing.TB, path, section string) string {
	t.Helper()
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	var out []string
	in, found := false, false
	for _, line := range strings.Split(string(raw), "\n") {
		if strings.HasPrefix(line, "## ") {
			in = strings.TrimSpace(strings.TrimPrefix(line, "## ")) == section
			found = found || in
			continue
		}
		if in {
			out = append(out, line)
		}
	}
	if !found {
		t.Fatalf("%s has no ## %s section", path, section)
	}
	body := strings.Join(out, "\n")
	if strings.TrimSpace(body) == "" {
		t.Fatalf("%s: ## %s is empty", path, section)
	}
	return body
}

// rows returns the table rows of the section whose first cell starts with a
// backticked span: the span, and the row's cells split on "|", trimmed, the
// first cell included.
func rows(t testing.TB, path, section string) (keys []string, cells [][]string) {
	t.Helper()
	for _, line := range strings.Split(Section(t, path, section), "\n") {
		if !strings.HasPrefix(line, "| `") {
			continue
		}
		cell := strings.TrimPrefix(line, "| `")
		end := strings.Index(cell, "`")
		if end < 0 {
			continue
		}
		parts := strings.Split(strings.Trim(strings.TrimSpace(line), "|"), "|")
		for i := range parts {
			parts[i] = strings.TrimSpace(parts[i])
		}
		keys = append(keys, cell[:end])
		cells = append(cells, parts)
	}
	if len(keys) == 0 {
		t.Fatalf("%s: no rows found under ## %s", path, section)
	}
	return keys, cells
}

// FirstColumn returns the first backticked span of the first cell of each table
// row in the section. It fails the test when the section has none.
func FirstColumn(t testing.TB, path, section string) []string {
	t.Helper()
	keys, _ := rows(t, path, section)
	return keys
}

// Columns returns, for each row's first backticked span, the cells under the
// named headers, trimmed, in the order the headers are given. It fails the
// test when a header is missing from the section's table or a row is short.
func Columns(t testing.TB, path, section string, headers ...string) map[string][]string {
	t.Helper()
	var header []string
	for _, line := range strings.Split(Section(t, path, section), "\n") {
		if strings.HasPrefix(line, "| ") && !strings.HasPrefix(line, "| `") && !strings.HasPrefix(line, "| ---") {
			header = nil
			for _, h := range strings.Split(strings.Trim(strings.TrimSpace(line), "|"), "|") {
				header = append(header, strings.TrimSpace(h))
			}
			break
		}
	}
	at := make([]int, len(headers))
	for i, h := range headers {
		at[i] = slices.Index(header, h)
		if at[i] < 0 {
			t.Fatalf("%s: ## %s has no %q column", path, section, h)
		}
	}
	keys, cells := rows(t, path, section)
	out := map[string][]string{}
	for r, key := range keys {
		for _, i := range at {
			if i >= len(cells[r]) {
				t.Fatalf("%s: the row of %s has %d cells, short of column %d", path, key, len(cells[r]), i+1)
			}
			out[key] = append(out[key], cells[r][i])
		}
	}
	return out
}
