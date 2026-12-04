package search

import (
	"slices"
	"strings"
	"unicode/utf8"

	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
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
	Role FieldRole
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
	// one sorts the kind's hits first and is not searched as text
	// (readKindWords).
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
			{Name: "title", Role: RoleTitle, Typo: true},
			{Name: "ref", Role: RoleTitle, Typo: true},
			{Name: "description", Role: RoleDescriptor},
			{Name: "notes", Role: RoleBody},
			{Name: "metadata", Role: RoleBody},
			{Name: "filename", Role: RoleBody},
		},
	},
	{
		Kind:                KindSourceType,
		DefaultInEverything: true,
		ContextSections:     []string{workspacelocation.SourceTypes},
		Fields: []MatchField{
			{Name: "label", Role: RoleTitle, Typo: true},
			{Name: "key", Role: RoleDescriptor, Typo: true},
			{Name: "description", Role: RoleDescriptor},
		},
	},
	{
		Kind:                KindMetadataField,
		DefaultInEverything: true,
		ContextSections:     []string{workspacelocation.Metadata},
		Fields: []MatchField{
			{Name: "label", Role: RoleTitle, Typo: true},
			{Name: "key", Role: RoleDescriptor, Typo: true},
			{Name: "description", Role: RoleDescriptor},
		},
	},
	{
		Kind:                KindEvidenceGraph,
		DefaultInEverything: true,
		ContextSections:     []string{workspacelocation.Sources},
		Fields: []MatchField{
			{Name: "title", Role: RoleTitle, Typo: true},
			{Name: "ref", Role: RoleTitle, Typo: true},
			{Name: "description", Role: RoleDescriptor},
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
				{Name: "title", Role: RoleTitle, Typo: true},
				{Name: "ref", Role: RoleTitle, Typo: true},
				{Name: "other", Role: RoleOtherName},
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

// readKindWords splits a query's tokens into the kinds its kind words name and
// the tokens left to search as text. A kind word beside another word is only a
// hint: its kind's hits sort first, and it matches no text. A query of kind
// words alone names no kind and keeps them all as text.
func readKindWords(tokens []string) (named map[string]bool, text []string) {
	for _, tok := range tokens {
		kind := ""
		for _, spec := range Registry {
			for _, w := range spec.Words {
				if tok == w || (len(tok) >= kindWordMinPrefix && strings.HasPrefix(w, tok)) {
					kind = spec.Kind
				}
			}
		}
		if kind == "" {
			text = append(text, tok)
			continue
		}
		if named == nil {
			named = map[string]bool{}
		}
		named[kind] = true
	}
	if len(text) == 0 {
		return nil, tokens
	}
	return named, text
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

// valueWords are the shipped registry's word rules, never catalog data: a text
// key reads nothing else.
var valueWords = matchregistry.Default().Value.Words

// queryTokens are a query's tokens twice: raw for snippets, and keys for
// matching a field once accents and punctuation are folded.
type queryTokens struct {
	raw, keys []string
}

// newQueryTokens keys each token at Equivalent, the level FTS retrieves at,
// and drops a token with no key.
func newQueryTokens(raw []string) queryTokens {
	q := queryTokens{raw: raw}
	for _, tok := range raw {
		if k, ok := valuecompare.TextKey(tok, valuecompare.Equivalent, valueWords); ok {
			q.keys = append(q.keys, k)
		}
	}
	return q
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
// that holds a word, and a raw snippet when that role
// is body (notes, metadata, filename). Cover is the letters of the distinct
// query keys a field contains over the letters of the field, at most 1.
func matchFields(spec KindSpec, values map[string]string, q queryTokens) (m fieldMatch, field, snippet string) {
	if len(q.keys) == 0 {
		return fieldMatch{}, "", ""
	}
	fieldKeys := make([]string, len(spec.Fields))
	for i, f := range spec.Fields {
		if values[f.Name] != "" {
			fieldKeys[i], _ = valuecompare.TextKey(values[f.Name], valuecompare.Equivalent, valueWords)
		}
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
		repeat := slices.Contains(q.keys[:k], key)
		for i, f := range spec.Fields {
			if fieldKeys[i] == "" || !strings.Contains(fieldKeys[i], key) {
				continue
			}
			wordRole = max(wordRole, f.Role)
			held[i] = true
			if !repeat {
				covered[i] += utf8.RuneCountInString(key)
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
		return fieldMatch{}, "", ""
	}
	m = fieldMatch{share: float64(matchedWords) / float64(len(q.keys)), role: role}
	for i, f := range spec.Fields {
		if !held[i] || f.Role != role {
			continue
		}
		if field == "" {
			field = f.Name
		}
		m.cover = max(m.cover, min(1, float64(covered[i])/float64(utf8.RuneCountInString(fieldKeys[i]))))
	}
	if role == RoleBody {
		snippet = snippetAround(values[field], q.raw, 48)
	}
	return m, field, snippet
}

// alternateMatch is the name or toponym line that matched when the title did not.
// Those lines are tagged in the secondary field (name: / toponym:).
func alternateMatch(secondary string, q queryTokens) (field, snippet string) {
	for _, line := range strings.Split(secondary, "\n") {
		var kind, text string
		switch {
		case strings.HasPrefix(line, searchindex.SecondaryTagName):
			kind, text = "name", strings.TrimPrefix(line, searchindex.SecondaryTagName)
		case strings.HasPrefix(line, searchindex.SecondaryTagToponym):
			kind, text = "place", strings.TrimPrefix(line, searchindex.SecondaryTagToponym)
		default:
			continue
		}
		key, ok := valuecompare.TextKey(text, valuecompare.Equivalent, valueWords)
		if !ok {
			continue
		}
		for _, tok := range q.keys {
			if strings.Contains(key, tok) {
				return kind, text
			}
		}
	}
	return "", ""
}

func snippetAround(value string, tokens []string, maxLen int) string {
	value = strings.TrimSpace(value)
	if value == "" {
		return ""
	}
	lower := strings.ToLower(value)
	idx := -1
	tokLen := 0
	for _, tok := range tokens {
		if i := strings.Index(lower, tok); i >= 0 {
			idx = i
			tokLen = len(tok)
			break
		}
	}
	if idx < 0 {
		if len(value) <= maxLen {
			return value
		}
		return value[:maxLen] + "…"
	}
	start := idx - 8
	if start < 0 {
		start = 0
	}
	end := idx + tokLen + 24
	if end > len(value) {
		end = len(value)
	}
	out := value[start:end]
	if start > 0 {
		out = "…" + out
	}
	if end < len(value) {
		out += "…"
	}
	if len(out) > maxLen+1 {
		out = out[:maxLen] + "…"
	}
	return out
}

// tokenize reads q's first maxQueryWords words.
func tokenize(q string) []string {
	q = strings.ToLower(strings.TrimSpace(q))
	if q == "" {
		return nil
	}
	var out []string
	for _, p := range strings.Fields(q) {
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
