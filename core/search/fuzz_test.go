package search

import (
	"strings"
	"testing"
	"unicode"
	"unicode/utf8"

	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
)

// FuzzSnippetAround: for any text and word the snippet is valid UTF-8, never
// longer than 48 characters besides its ellipses, never starts with a mark
// apart from its letter, and holds the word whenever the word's text span fits.
func FuzzSnippetAround(f *testing.F) {
	for _, seed := range [][2]string{
		{"Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802", "quebec"},
		{strings.Repeat("İ", 12) + " zemblanity", "zemblanity"},
		{strings.Repeat("Ⱥ", 30) + " zemblanity", "zemblanity"},
		{"Registre de Québec en 1802", "quebec"},
		{"a" + strings.Repeat(" ", 60) + "b", "ab"},
		{"", "x"},
	} {
		f.Add(seed[0], seed[1])
	}
	f.Fuzz(func(t *testing.T, value, word string) {
		if !utf8.ValidString(value) || !utf8.ValidString(word) {
			t.Skip()
		}
		q := newQueryTokens([]string{word}, nil)
		got := snippetAround(value, q.keys, nil, 48)
		if !utf8.ValidString(got) {
			t.Fatalf("invalid UTF-8 %q", got)
		}
		core := strings.TrimSuffix(strings.TrimPrefix(got, "…"), "…")
		if n := utf8.RuneCountInString(core); n > 48 {
			t.Fatalf("%d characters in %q", n, got)
		}
		if r, _ := utf8.DecodeRuneInString(core); unicode.Is(unicode.Mn, r) && !strings.HasPrefix(strings.TrimSpace(value), core) {
			t.Fatalf("starts with a mark: %q", got)
		}
		if len(q.keys) == 0 {
			return
		}
		spans, _ := valuecompare.TextKeySpans(value, valuecompare.Equivalent, valueWords)
		at := keyAt(spans, q.keys[0].key, false)
		if at < 0 {
			return
		}
		last := spans.From[at+len(q.keys[0].key)-1]
		_, size := utf8.DecodeRuneInString(value[last:])
		if utf8.RuneCountInString(value[spans.From[at]:last+size]) > 48 {
			return
		}
		if k, _ := valuecompare.TextKey(core, valuecompare.Equivalent, valueWords); !strings.Contains(k, q.keys[0].key) {
			t.Fatalf("snippet %q lost %q", got, q.keys[0].key)
		}
	})
}
