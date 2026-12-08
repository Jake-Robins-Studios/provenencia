package search

import (
	"slices"
	"strings"
	"unicode"
	"unicode/utf8"

	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/workcount"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
)

// FieldRole is what a registry field is to the researcher, which is all ranking
// reads: a hit's best matched field decides its place, never a number. A higher
// role ranks first. Zero is no match.
type FieldRole int

const (
	// RoleBody is text that rolls up from child records (notes, metadata,
	// filenames).
	RoleBody FieldRole = iota + 1
	// RoleDescriptor is text that describes the record (a description, a
	// type's or field's key).
	RoleDescriptor
	// RoleOtherName is a handle's other names.
	RoleOtherName
	// RoleTitle is what names the record (title, label, ref).
	RoleTitle
)

// MatchField is one field a kind matches a query against, and its role.
type MatchField struct {
	Name string
	// Column is the part of the search document the field reads. The index
	// stores the key of each part (searchindex.Upsert).
	Column searchindex.Column
	Role   FieldRole
	// Typo is whether the typo pass compares a misspelled word against this
	// field.
	Typo bool
}

// FuzzyShortlist gates the S3-11 typo shortlist pass (trigram OR +
// Jaro–Winkler). Never full-catalog fuzzy scan — only a capped trigram
// candidate set.
var FuzzyShortlist = struct {
	// MinTokenRunes skips short tokens (trigrams need ≥3; typos need room).
	MinTokenRunes int
	// CandidateCap limits rows merged from the trigram index per Search.
	CandidateCap int
	// JaroWinklerMin is the similarity gate against title/ref/label/key.
	JaroWinklerMin float64
}{
	MinTokenRunes:  4,
	CandidateCap:   150,
	JaroWinklerMin: 0.86,
}

// KindSpec is one searchable navigable root in the registry.
type KindSpec struct {
	Kind                string
	DefaultInEverything bool
	// Priority orders kinds that match equally well. Higher is preferred.
	Priority int
	// ContextSections sort this kind first, among hits matched as well, when
	// Query.Location.Section is one of them.
	ContextSections []string
	Fields          []MatchField
	// Handle marks a Conclusion handle kind (a primary kind): its hits
	// carry member counts and read the handle field map.
	Handle bool
	// Words name the kind in a query ("person", "org"). Beside another word,
	// one sorts the kind's hits first, and it is still searched as text, held
	// only where a word starts (readKindWords).
	Words []string
}

// Registry is the declarative searchable-kind table for Spike 3+.
var Registry = []KindSpec{
	{
		Kind:                KindSource,
		DefaultInEverything: true,
		ContextSections:     []string{workspacelocation.Sources},
		Priority:            1,
		Fields: []MatchField{
			{Name: "title", Column: searchindex.ColTitle, Role: RoleTitle, Typo: true},
			{Name: "ref", Column: searchindex.ColRef, Role: RoleTitle, Typo: true},
			{Name: "description", Column: searchindex.ColSecondary, Role: RoleDescriptor},
			{Name: "notes", Column: searchindex.ColNote, Role: RoleBody},
			{Name: "metadata", Column: searchindex.ColMetadata, Role: RoleBody},
			{Name: "filename", Column: searchindex.ColFilename, Role: RoleBody},
		},
	},
	{
		Kind:                KindSourceType,
		DefaultInEverything: true,
		ContextSections:     []string{workspacelocation.SourceTypes},
		Fields: []MatchField{
			{Name: "label", Column: searchindex.ColTitle, Role: RoleTitle, Typo: true},
			{Name: "key", Column: searchindex.ColSecondary, Role: RoleDescriptor, Typo: true},
			{Name: "description", Column: searchindex.ColSecondary, Role: RoleDescriptor},
		},
	},
	{
		Kind:                KindMetadataField,
		DefaultInEverything: true,
		ContextSections:     []string{workspacelocation.Metadata},
		Fields: []MatchField{
			{Name: "label", Column: searchindex.ColTitle, Role: RoleTitle, Typo: true},
			{Name: "key", Column: searchindex.ColSecondary, Role: RoleDescriptor, Typo: true},
			{Name: "description", Column: searchindex.ColSecondary, Role: RoleDescriptor},
		},
	},
	{
		Kind:                KindEvidenceGraph,
		DefaultInEverything: true,
		ContextSections:     []string{workspacelocation.Sources},
		Fields: []MatchField{
			{Name: "title", Column: searchindex.ColTitle, Role: RoleTitle, Typo: true},
			{Name: "ref", Column: searchindex.ColRef, Role: RoleTitle, Typo: true},
			{Name: "description", Column: searchindex.ColSecondary, Role: RoleDescriptor},
		},
	},
}

// Handle kinds join the omnibar default (S9-35). Priority, high to low:
// persons, events, places and organizations, then sources (1, above). Types and fields stay at 0.
// Documents are match text from the list summaries.
func init() {
	handle := func(kind string, priority int, words ...string) {
		Registry = append(Registry, KindSpec{
			Kind:                kind,
			DefaultInEverything: true,
			Priority:            priority,
			Handle:              true,
			Words:               words,
			Fields: []MatchField{
				{Name: "title", Column: searchindex.ColTitle, Role: RoleTitle, Typo: true},
				{Name: "ref", Column: searchindex.ColRef, Role: RoleTitle, Typo: true},
				{Name: "other", Column: searchindex.ColSecondary, Role: RoleOtherName},
			},
		})
	}
	handle(KindPerson, 4, "person", "people")
	handle(KindEvent, 3, "event")
	handle(KindPlace, 2, "place")
	handle(KindOrganization, 2, "organization", "org")
}

// kindWordMinPrefix is the shortest start of a kind word that names the kind
// while it is typed ("orga"); a shorter one ("eve", "or") is only text.
const kindWordMinPrefix = 4

// readKindWords reads which of a query's tokens are kind words and the kinds
// they name. A kind word beside another word is a hint, and its kind's hits
// sort first; every token is still searched as text. A query of kind words
// alone names no kind and marks no token.
func readKindWords(tokens []string) (named map[string]bool, kindWord []bool) {
	kindWord = make([]bool, len(tokens))
	some, all := false, true
	for i, tok := range tokens {
		kind := ""
		for _, spec := range Registry {
			for _, w := range spec.Words {
				if tok == w || (len(tok) >= kindWordMinPrefix && strings.HasPrefix(w, tok)) {
					kind = spec.Kind
				}
			}
		}
		if kind == "" {
			all = false
			continue
		}
		some = true
		kindWord[i] = true
		if named == nil {
			named = map[string]bool{}
		}
		named[kind] = true
	}
	if !some || all {
		return nil, nil
	}
	return named, kindWord
}

// fieldColumn is the part the named field reads.
func (s KindSpec) fieldColumn(name string) searchindex.Column {
	for _, f := range s.Fields {
		if f.Name == name {
			return f.Column
		}
	}
	return ""
}

// effectiveKinds is the kinds a query may return: q.Kinds that the registry
// knows, else every DefaultInEverything kind.
func effectiveKinds(requested []string) []string {
	var out []string
	if len(requested) > 0 {
		for _, k := range requested {
			if _, ok := kindSpec(k); ok {
				out = append(out, k)
			}
		}
		return out
	}
	for _, s := range Registry {
		if s.DefaultInEverything {
			out = append(out, s.Kind)
		}
	}
	return out
}

// kindClause is " AND <col> IN (?, …)" for the kinds, with its args.
func kindClause(col string, kinds []string) (string, []any) {
	args := make([]any, len(kinds))
	marks := make([]string, len(kinds))
	for i, k := range kinds {
		args[i] = k
		marks[i] = "?"
	}
	return " AND " + col + " IN (" + strings.Join(marks, ", ") + ")", args
}

func kindSpec(kind string) (KindSpec, bool) {
	for _, s := range Registry {
		if s.Kind == kind {
			return s, true
		}
	}
	return KindSpec{}, false
}

// inSection reports whether the query's section is one the kind sorts first in.
func inSection(spec KindSpec, section string) bool {
	section = strings.TrimSpace(section)
	if section == "" {
		return false
	}
	for _, s := range spec.ContextSections {
		if s == section {
			return true
		}
	}
	return false
}

// queryKey is one query token as a key: its letters once accents and
// punctuation are folded, and whether it is a kind word beside another word.
type queryKey struct {
	key      string
	kindWord bool
}

// queryTokens are a query's keys, in query order.
type queryTokens struct {
	keys []queryKey
}

// newQueryTokens keys each token at Equivalent, the level FTS retrieves at,
// and drops a token with no key. kindWord marks the tokens that are kind
// words (readKindWords); nil marks none.
func newQueryTokens(tokens []string, kindWord []bool) queryTokens {
	var q queryTokens
	for i, tok := range tokens {
		if k := searchindex.MatchKey(tok); k != "" {
			q.keys = append(q.keys, queryKey{key: k, kindWord: i < len(kindWord) && kindWord[i]})
		}
	}
	return q
}

// TextsSplit counts the candidates whose document text was split into parts:
// ranking reads stored keys and splits a text only for a kind key, the typo
// shortlist and the page's snippets.
var TextsSplit = workcount.New("candidate texts split")

// docFields is one candidate's field keys, as the index stored them, and its
// texts, split the first time one is read.
type docFields struct {
	keys  map[searchindex.Column]string
	split func() map[searchindex.Column]string
	texts map[searchindex.Column]string
}

func newDocFields(d docRow) *docFields {
	return &docFields{
		keys: searchindex.FieldKeys(d.fieldKeys),
		split: func() map[searchindex.Column]string {
			return searchindex.ColumnTexts(d.title, d.ref, d.secondary, d.body)
		},
	}
}

// key is the stored key of a part: empty when the part holds no word.
func (f *docFields) key(c searchindex.Column) string { return f.keys[c] }

// text is the text of a part. The first call splits every part's text.
func (f *docFields) text(c searchindex.Column) string {
	if f.texts == nil {
		TextsSplit.Add(1)
		f.texts = f.split()
	}
	return f.texts[c]
}

// keyedField is one field's key and, for a kind key's word starts, its text.
// spans is built the first time a kind key needs a word start.
type keyedField struct {
	key   string
	text  func() string
	spans *valuecompare.KeySpans
}

// holds reports whether the field holds k: a plain key anywhere in the field's
// letters, a kind key only where a word starts.
func (f *keyedField) holds(k queryKey) bool {
	if f.key == "" || !strings.Contains(f.key, k.key) {
		return false
	}
	if !k.kindWord {
		return true
	}
	if f.spans == nil {
		spans := searchindex.MatchKeySpans(f.text())
		f.spans = &spans
	}
	return f.spans.Index(k.key, true) >= 0
}

// fieldMatch is what a kind's fields say about a query: the share of its
// words some field holds, the best role among the fields that hold one, and how
// much of the best field at that role the words cover.
type fieldMatch struct {
	share, cover float64
	role         FieldRole
}

// matchFields measures q against a kind's fields: the match, whose role is the
// best role every matched word reaches, the first declared field at that role
// that holds a word, and a snippet when that role
// is body (notes, metadata, filename). Cover is the letters of the distinct
// query keys a field contains over the letters of the field, at most 1.
// Ranking builds no snippet; the page does (snippetAround).
func matchFields(spec KindSpec, df *docFields, q queryTokens) (m fieldMatch, field string) {
	if len(q.keys) == 0 {
		return fieldMatch{}, ""
	}
	fields := make([]keyedField, len(spec.Fields))
	for i, f := range spec.Fields {
		fields[i] = keyedField{key: df.key(f.Column), text: func() string { return df.text(f.Column) }}
	}
	held := make([]bool, len(spec.Fields))
	covered := make([]int, len(spec.Fields))
	// role is the best role every matched word reaches: the lowest of each
	// word's best role, so "Robins" in a title and "Doug" in a description
	// match at the description's role, below a title that holds both.
	var role FieldRole
	matchedWords := 0
	for k, key := range q.keys {
		var wordRole FieldRole
		repeat := slices.ContainsFunc(q.keys[:k], func(o queryKey) bool { return o.key == key.key })
		for i, f := range spec.Fields {
			if !fields[i].holds(key) {
				continue
			}
			wordRole = max(wordRole, f.Role)
			held[i] = true
			if !repeat {
				covered[i] += utf8.RuneCountInString(key.key)
			}
		}
		if wordRole == 0 {
			continue
		}
		matchedWords++
		if role == 0 {
			role = wordRole
		} else {
			role = min(role, wordRole)
		}
	}
	if matchedWords == 0 {
		return fieldMatch{}, ""
	}
	m = fieldMatch{share: float64(matchedWords) / float64(len(q.keys)), role: role}
	for i, f := range spec.Fields {
		if !held[i] || f.Role != role {
			continue
		}
		if field == "" {
			field = f.Name
		}
		m.cover = max(m.cover, min(1, float64(covered[i])/float64(utf8.RuneCountInString(fields[i].key))))
	}
	return m, field
}

// alternateMatch is the name or toponym line that matched when the title did not.
// Those lines are tagged in the secondary field (name: / toponym:).
func alternateMatch(secondary string, q queryTokens) (field, snippet string) {
	for _, name := range searchindex.OtherNames(secondary) {
		f := keyedField{key: searchindex.MatchKey(name.Text), text: func() string { return name.Text }}
		for _, tok := range q.keys {
			if f.holds(tok) {
				return name.Field, name.Text
			}
		}
	}
	return "", ""
}

// snippetAround is the part of value around the first query key it holds,
// cut between letters from the original text: the key's own fold finds the
// match, so a snippet never reads a byte of the text as another. A plain key
// is found anywhere, else a kind key at a word start. The snippet is at most
// maxLen characters besides an ellipsis on each side that was cut.
func snippetAround(value string, keys []queryKey, maxLen int) string {
	spans := searchindex.MatchKeySpans(value)
	lo := len(value) - len(strings.TrimLeftFunc(value, unicode.IsSpace))
	hi := len(strings.TrimRightFunc(value, unicode.IsSpace))
	if lo >= hi {
		return ""
	}
	start, end := -1, 0
	for _, wantKind := range []bool{false, true} {
		for _, k := range keys {
			if k.kindWord != wantKind {
				continue
			}
			if at := spans.Index(k.key, k.kindWord); at >= 0 {
				start, end = spans.TextRange(value, at, len(k.key))
				break
			}
		}
		if start >= 0 {
			break
		}
	}
	if start < 0 {
		out, cut := valuecompare.FirstLetters(value[lo:hi], maxLen)
		if cut {
			out += "…"
		}
		return out
	}
	end = min(end, hi)
	// Leading context shrinks so a span that fits the cut keeps its end.
	context := 8
	if n := utf8.RuneCountInString(value[start:end]); n <= maxLen {
		context = min(context, maxLen-n)
	}
	before, cutBefore := valuecompare.LastLetters(value[lo:start], context)
	after, cutAfter := valuecompare.FirstLetters(value[end:hi], 24)
	out, cutOut := valuecompare.FirstLetters(before+value[start:end]+after, maxLen)
	if cutOut {
		cutAfter = true
	}
	if cutBefore {
		out = "…" + out
	}
	if cutAfter {
		out += "…"
	}
	return out
}

// tokenize reads q's first maxQueryWords words. A control character breaks
// words like a space, and is never part of one.
func tokenize(q string) []string {
	q = strings.ToLower(strings.TrimSpace(q))
	if q == "" {
		return nil
	}
	var out []string
	for _, p := range strings.FieldsFunc(q, func(r rune) bool { return unicode.IsSpace(r) || unicode.IsControl(r) }) {
		p = strings.Trim(p, `"'.,;:!?()[]{}`)
		if p != "" {
			out = append(out, p)
		}
		if len(out) == maxQueryWords {
			break
		}
	}
	return out
}
