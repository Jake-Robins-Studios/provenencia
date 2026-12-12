// Package conclusiontitle is the one rule that says what titles a Conclusion
// handle: its recorded name, else its working label, else its ref. It chooses a
// source, not text: the app draws the name for the kind, the label, or the ref.
//
// Every reader of a handle's title (summary rows, list order, search, the
// Event naming matrix) and the write that stores a label read this package, so
// they cannot disagree. Pure; it imports only golang.org/x/text, for the one
// title collation.
package conclusiontitle

import (
	"bytes"
	"strings"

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

// titleCollator is built once. Constructing it sorts the whole collation
// table, which is most of a list's time when every call makes a new one.
var titleCollator = collate.New(language.Und, collate.IgnoreCase, collate.IgnoreDiacritics)

// SortKey is the one title collation: the Unicode root collation key of a
// title, ignoring case and diacritics (Montréal beside Montreal), the same in
// every locale. Keys compare bytewise. Every title order reads it: the list
// keys and the order of an Event's organizations in its title.
func SortKey(title string) []byte {
	var buf collate.Buffer
	return bytes.Clone(titleCollator.KeyFromString(&buf, title))
}
