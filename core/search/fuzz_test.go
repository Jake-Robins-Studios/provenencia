package search

import (
	"strings"
	"testing"
	"unicode"
	"unicode/utf8"

	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
)

// FuzzSnippetAround: for any text and word, valid UTF-8 or not, and the word
// read as a kind word or not, snippetAround does not panic. For valid input the
// snippet is valid UTF-8, never longer than 48 characters besides its
// ellipses, never starts with a mark apart from its letter, and holds the word
// whenever the word's text span fits.
func FuzzSnippetAround(f *testing.F) {
	for _, seed := range []struct {
		value, word string
		kindWord    bool
	}{
		{"Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802", "quebec", false},
		{strings.Repeat("İ", 12) + " zemblanity", "zemblanity", false},
		{strings.Repeat("Ⱥ", 30) + " zemblanity", "zemblanity", false},
		{"Registre de Québec en 1802", "quebec", false},
		{"a" + strings.Repeat(" ", 60) + "b", "ab", false},
		{"event register of the Robins family", "event", true},
		{"Que\xffbec \xe9vent", "event", true},
		{"", "x", false},
	} {
		f.Add(seed.value, seed.word, seed.kindWord)
	}
	f.Fuzz(func(t *testing.T, value, word string, kindWord bool) {
		q := newQueryTokens([]string{word}, []bool{kindWord})
		got := snippetAround(value, q.keys, 48)
		if !utf8.ValidString(value) || !utf8.ValidString(word) {
			return
		}
		if !utf8.ValidString(got) {
			t.Fatalf("invalid UTF-8 %q", got)
		}
		core := strings.TrimSuffix(strings.TrimPrefix(got, "…"), "…")
		if n := utf8.RuneCountInString(core); n > 48 {
			t.Fatalf("%d characters in %q", n, got)
		}
		if r, _ := utf8.DecodeRuneInString(core); unicode.IsMark(r) && !strings.HasPrefix(strings.TrimSpace(value), core) {
			t.Fatalf("starts with a mark: %q", got)
		}
		if len(q.keys) == 0 {
			return
		}
		key := q.keys[0]
		spans := searchindex.MatchKeySpans(value)
		at := spans.Index(key.key, key.kindWord)
		if at < 0 {
			return
		}
		from, to := spans.TextRange(value, at, len(key.key))
		if utf8.RuneCountInString(value[from:to]) > 48 {
			return
		}
		if k := searchindex.MatchKey(core); !strings.Contains(k, key.key) {
			t.Fatalf("snippet %q lost %q", got, key.key)
		}
	})
}

// FuzzMatchFieldsStoredKeys: for any stored field_keys value, texts and
// query word, valid UTF-8 or not, matchFields does not panic, with a plain
// word or a kind word, and its cover stays within 0 and 1.
func FuzzMatchFieldsStoredKeys(f *testing.F) {
	spec, _ := kindSpec(KindSource)
	for _, seed := range []struct{ stored, title, body, word string }{
		{"", "", "", "robins"},
		{"title\trobinsfamily\nnote\tlafamillerobins", "Robins family", "la famille Robins", "robins"},
		{"no tab at all", "Robins", "Robins", "robins"},
		{"note\tq\xffbec", "Que\xffbec", "\xe9vent", "event"},
		{"title\t\nnote\t", "x", "y", ""},
	} {
		f.Add(seed.stored, seed.title, seed.body, seed.word)
	}
	f.Fuzz(func(t *testing.T, stored, title, body, word string) {
		df := &docFields{
			keys:  searchindex.FieldKeys(stored),
			split: func() map[searchindex.Column]string { return searchindex.ColumnTexts(title, "", "", body) },
		}
		for _, kindWord := range []bool{false, true} {
			q := newQueryTokens([]string{word, "robins"}, []bool{kindWord})
			m, _ := matchFields(spec, df, q)
			if m.cover < 0 || m.cover > 1 {
				t.Fatalf("cover %v out of range for %q", m.cover, stored)
			}
		}
	})
}
