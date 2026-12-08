package searchindex

import (
	"slices"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
)

// MatchKey is a text's comparison key at Equivalent, with the word rules the
// index writes: accents and punctuation folded, no separator between words.
// Empty when the text has no word. The writer, the query and the spans read
// it, so they cannot differ.
func MatchKey(text string) string {
	k, ok := valuecompare.TextKey(text, valuecompare.Equivalent, valueWords)
	if !ok {
		return ""
	}
	return k
}

// MatchKeySpans is MatchKey with the offsets of each key byte in text.
func MatchKeySpans(text string) valuecompare.KeySpans {
	spans, _ := valuecompare.TextKeySpans(text, valuecompare.Equivalent, valueWords)
	return spans
}

// Column is one part of a search document that a match field reads: a docs
// column, or a part of the tagged body.
type Column string

const (
	ColTitle     Column = "title"
	ColRef       Column = "ref"
	ColSecondary Column = "secondary"
	ColNote      Column = "note"
	ColMetadata  Column = "metadata"
	ColFilename  Column = "filename"
)

// Tagged body line prefixes for Source rollups, read by splitTaggedBody.
const (
	bodyTagNote     = "note:\t"
	bodyTagMetadata = "metadata:\t"
	bodyTagFilename = "filename:\t"
)

// Tagged secondary line prefixes for handle documents. OtherNames reads the
// name and toponym tags; the alias tag only makes the line findable:
// folded-in nicknames, a type term, the kind word. Each tag is ASCII
// punctuation and a tab, which the tokenizer drops as separators, so no tag
// word is searchable.
const (
	secondaryTagName    = "=\t"
	secondaryTagToponym = "@\t"
	secondaryTagAlias   = "~\t"
)

// ColumnTexts is the text of every part of a document: its title, its ref as
// the FTS ref column holds it, its secondary, and the three parts of a Source's
// tagged body. A part the document has none of is empty.
func ColumnTexts(title, ref, secondary, body string) map[Column]string {
	notes, metadata, filename := splitTaggedBody(body)
	return map[Column]string{
		ColTitle:     title,
		ColRef:       RefMatchText(ref),
		ColSecondary: secondary,
		ColNote:      notes,
		ColMetadata:  metadata,
		ColFilename:  filename,
	}
}

// splitTaggedBody reads the three parts of a Source's tagged body. A line with
// no tag continues a note or a metadata value of several lines, and is read as
// notes.
func splitTaggedBody(body string) (notes, metadata, filename string) {
	var noteParts, metaParts, fileParts []string
	for _, line := range strings.Split(body, "\n") {
		switch {
		case strings.HasPrefix(line, bodyTagNote):
			noteParts = append(noteParts, strings.TrimPrefix(line, bodyTagNote))
		case strings.HasPrefix(line, bodyTagMetadata):
			metaParts = append(metaParts, strings.TrimPrefix(line, bodyTagMetadata))
		case strings.HasPrefix(line, bodyTagFilename):
			fileParts = append(fileParts, strings.TrimPrefix(line, bodyTagFilename))
		default:
			if t := strings.TrimSpace(line); t != "" {
				noteParts = append(noteParts, t)
			}
		}
	}
	return strings.Join(noteParts, "\n"), strings.Join(metaParts, "\n"), strings.Join(fileParts, "\n")
}

// OtherName is one tagged name or toponym line of a handle's secondary text.
type OtherName struct {
	Field string // "name" or "place"
	Text  string
}

// OtherNames reads the name and toponym lines of a handle's secondary text, in
// order.
func OtherNames(secondary string) []OtherName {
	var out []OtherName
	for _, line := range strings.Split(secondary, "\n") {
		switch {
		case strings.HasPrefix(line, secondaryTagName):
			out = append(out, OtherName{Field: "name", Text: strings.TrimPrefix(line, secondaryTagName)})
		case strings.HasPrefix(line, secondaryTagToponym):
			out = append(out, OtherName{Field: "place", Text: strings.TrimPrefix(line, secondaryTagToponym)})
		}
	}
	return out
}

// encodeFieldKeys is the field_keys column: the MatchKey of each part, one
// "name<TAB>key" line per part, sorted by name. A part with no key has no
// line. A key holds no tab or newline (the word rules drop every space).
func encodeFieldKeys(texts map[Column]string) string {
	names := make([]string, 0, len(texts))
	for c := range texts {
		names = append(names, string(c))
	}
	slices.Sort(names)
	var lines []string
	for _, name := range names {
		if k := MatchKey(texts[Column(name)]); k != "" {
			lines = append(lines, name+"\t"+k)
		}
	}
	return strings.Join(lines, "\n")
}

// FieldKeys reads a field_keys column. A line with no tab or with an empty key
// is skipped. The keys are substrings of stored.
func FieldKeys(stored string) map[Column]string {
	out := make(map[Column]string, 6)
	for line := range strings.SplitSeq(stored, "\n") {
		name, key, ok := strings.Cut(line, "\t")
		if !ok || key == "" {
			continue
		}
		out[Column(name)] = key
	}
	return out
}
