// Package conclusiontitle is the one rule that says what titles a Conclusion
// handle: its recorded name, else its working label, else its ref. It chooses a
// source, not text: the app draws the name for the kind, the label, or the ref.
//
// Every reader of a handle's title (summary rows, list order, search, the
// Event naming matrix) and the write that stores a label read this package, so
// they cannot disagree. It imports only golang.org/x/text, for the one title
// collation, and holds that collator behind a lock.
package conclusiontitle

import (
	"bytes"
	"sort"
	"strings"
	"sync"

	"golang.org/x/text/collate"
	"golang.org/x/text/language"
)

// Source is where a handle's title comes from.
type Source string

const (
	// SourceName: the kind's title Property (a person's name, a place's
	// toponym, an Event's matrix title).
	SourceName Source = "name"
	// SourceLabel: the researcher's working label.
	SourceLabel Source = "label"
	// SourceRef: the handle's ref.
	SourceRef Source = "ref"
)

// Sources returns every source, a new slice in precedence order on each call.
func Sources() []Source {
	return []Source{SourceName, SourceLabel, SourceRef}
}

// Label is the label a title reads: the label with surrounding space trimmed.
// It is the one label normalizer; a blank label reads as none.
func Label(label string) string {
	return strings.TrimSpace(label)
}

// Choose applies the rule: a named handle is titled by its name, else a
// non-blank label, else the ref.
func Choose(named bool, label string) Source {
	switch {
	case named:
		return SourceName
	case Label(label) != "":
		return SourceLabel
	default:
		return SourceRef
	}
}

// Names is the one rule for "a value titles a handle": it is a name value, or
// text that Label leaves non-blank. Each reader passes its own test for the
// name value (a kept row's Name, a graph Observation's NameID).
func Names(hasName bool, text string) bool {
	return hasName || Label(text) != ""
}

// KeptNamesText is the text a handle titled by its kept names reads: the first
// non-blank name, trimmed, else the label as Label reads it, else "". It is the
// one rule for a Place's or an Organization's title text.
func KeptNamesText(names []string, label string) string {
	for _, name := range names {
		if name = strings.TrimSpace(name); name != "" {
			return name
		}
	}
	return Label(label)
}

// titleCollator is built once. Constructing it sorts the whole collation
// table, which is most of a list's time when every call makes a new one. A
// collator keeps scratch state between calls, so collatorMu guards it.
var (
	titleCollator = collate.New(language.Und, collate.IgnoreCase, collate.IgnoreDiacritics)
	collatorMu    sync.Mutex
)

// SortKey is the one title collation: the Unicode root collation key of a
// title, ignoring case and diacritics (Montréal beside Montreal), the same in
// every locale. Keys compare bytewise. Every title order reads it: the list
// keys and the order of an Event's organizations in its title.
func SortKey(title string) []byte {
	var buf collate.Buffer
	collatorMu.Lock()
	defer collatorMu.Unlock()
	return bytes.Clone(titleCollator.KeyFromString(&buf, title))
}

// Key is a row's place in a list's order: rows with Last false first, then
// Primary bytewise, then Ref bytewise. Ref is always lowercased. A title order
// builds it with TitleKey; the date orders fill it themselves.
type Key struct {
	Last    bool
	Primary []byte
	Ref     string
}

// Less is whether k sorts before o.
func (k Key) Less(o Key) bool {
	if k.Last != o.Last {
		return o.Last
	}
	if c := bytes.Compare(k.Primary, o.Primary); c != 0 {
		return c < 0
	}
	return k.Ref < o.Ref
}

// TitleKey is title order as a key: a row with no title last, then the root
// collation key of the trimmed title, then the lowercased ref. It is the one
// function that turns a title and a ref into a place in title order.
func TitleKey(title, ref string) Key {
	title = strings.TrimSpace(title)
	ref = strings.ToLower(ref)
	if title == "" {
		return Key{Last: true, Ref: ref}
	}
	return Key{Primary: SortKey(title), Ref: ref}
}

// SortByKey computes each row's key once, sorts stably by Key.Less, and writes
// the rows back. Rows with equal keys keep their order.
func SortByKey[T any](rows []T, key func(T) Key) {
	type keyed struct {
		row T
		key Key
	}
	keyedRows := make([]keyed, len(rows))
	for i := range rows {
		keyedRows[i] = keyed{row: rows[i], key: key(rows[i])}
	}
	sort.SliceStable(keyedRows, func(i, j int) bool {
		return keyedRows[i].key.Less(keyedRows[j].key)
	})
	for i := range rows {
		rows[i] = keyedRows[i].row
	}
}

// SortByTitle orders any titled row by the title the caller supplies, ignoring
// case and diacritics (Montréal beside Montreal), by the Unicode root collation
// so the order is the same in every locale. A row with no title sorts last, by
// ref. Ties break by ref. This is the one owner of title order: the lists, the
// search and an Event's organizations in its title all sort through it.
func SortByTitle[T any](rows []T, title func(T) string, ref func(T) string) {
	SortByKey(rows, func(row T) Key { return TitleKey(title(row), ref(row)) })
}
