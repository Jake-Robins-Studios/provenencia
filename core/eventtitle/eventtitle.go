// Package eventtitle chooses which rule of the Event naming matrix (Spike 9
// R4, Q10) titles an Event, and the parts that rule uses. Choose is the one
// builder: a layer reads its store into Facts and applies no title rule of its
// own. The app fills an L10n template per rule, so the matrix stays
// localizable; MatchText is the one English rendering, for search only.
//
// Canonical summaries and Evidence graph cards choose through Choose; search
// documents read the summary's plan. So each surface titles an Event the same
// way within its layer: the Conclusion side and the Evidence graph each have
// their order. The Conclusion order is recorded name, research label, the
// count rule, ref. The graph order is recorded name, the count rule, card
// label, type at place, type, ref.
package eventtitle

import (
	"bytes"
	"sort"
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
)

// Rule is one row of the naming matrix; RuleLabel fires for the research label
// second or the card label fifth.
type Rule string

const (
	// RuleRecordedName: the event_name Property (The Great Fire of 1849).
	RuleRecordedName Rule = "recorded_name"
	// RuleLabel: the research label or the card label, whichever titled.
	RuleLabel Rule = "label"
	// RuleOne: {Type} of {subject}, for exactly one subject.
	RuleOne Rule = "one"
	// RuleCouple: {Type} of {a} and {b}, for exactly two subjects.
	RuleCouple Rule = "couple"
	// RuleEtAl: {Type} of {first} et al., for three or more subjects.
	RuleEtAl Rule = "et_al"
	// RuleTypeAtPlace: {Type} at {place}; Event at {place} with no type.
	RuleTypeAtPlace Rule = "type_at_place"
	// RuleType: Unspecified {type}.
	RuleType Rule = "type"
	// RuleRef: the handle or Subject ref.
	RuleRef Rule = "ref"
)

// Rules returns every rule, a new slice on each call.
func Rules() []Rule {
	return []Rule{RuleRecordedName, RuleLabel, RuleOne, RuleCouple, RuleEtAl, RuleTypeAtPlace, RuleType, RuleRef}
}

// TitleSource maps the rule to the title source every handle shares: the label
// rule is the label, the ref rule is the ref, every other row is a name.
func (r Rule) TitleSource() conclusiontitle.Source {
	switch r {
	case RuleLabel:
		return conclusiontitle.SourceLabel
	case RuleRef:
		return conclusiontitle.SourceRef
	default:
		return conclusiontitle.SourceName
	}
}

// OwnTitleSource is the title source when only the Event's own values count: a
// recorded name is a name, a research label is a label, and a title composed
// from its type, people or place, or from a card label, is the ref. It is the
// shared rule's first step alone, what TitleSource reads when a composed title
// does not count.
func (p Plan) OwnTitleSource() conclusiontitle.Source {
	return conclusiontitle.Choose(p.Parts.RecordedName != "", p.Parts.ResearchLabel)
}

// Own is the Event's own words. Choose trims each.
type Own struct {
	RecordedName string
	// ResearchLabel is the Conclusion handle's working label; the summary
	// path fills it and the graph path never does.
	ResearchLabel string
	// CardLabel is the graph card's label (subjects.label); the graph path
	// fills it and the summary path never does.
	CardLabel string
	Ref       string
	TypeKey   string
	// TypeOrigin is the type term's origin; the key names a product type only
	// when it is the product's.
	TypeOrigin string
	TypeLabel  string
}

// Named is one entity on the event, as its layer reads it.
type Named struct {
	// Ref is the entity's ref in the layer's store; Choose keeps the first
	// entry per non-empty Ref.
	Ref  string
	Name *namevalue.Value // a person's name
	// Names are an organization's or place's names, in rank order.
	Names []string
	// Label is the research label (summary) or the card label (graph).
	Label string
}

// Text is the entity's first non-blank name, trimmed, else its label, trimmed,
// else "".
func (n Named) Text() string {
	for _, name := range n.Names {
		if name = strings.TrimSpace(name); name != "" {
			return name
		}
	}
	return conclusiontitle.Label(n.Label)
}

// Facts are what a layer reads of an Event for its title.
type Facts struct {
	Own
	// People are the subject-role persons, in the layer's order.
	People []Named
	// Organizations are the organizations that take part in the event, in any
	// order: Choose puts them in name order.
	Organizations []Named
	// Places are the event's places, in the layer's order.
	Places []Named
}

// Subject is one subject of the title: a person or an organization.
type Subject struct {
	Name *namevalue.Value // a person; nil for an organization or an unnamed person
	Text string           // an organization
}

// Parts are what an Event's title reads, once chosen.
type Parts struct {
	Own
	// Subjects are the title's subjects: the people when there are any, else the
	// organizations in name order.
	Subjects []Subject
	// Place is the first named place; chains are not part of a title.
	Place string
}

// Plan is the chosen rule and the parts, trimmed. The rule says which
// parts the template reads.
type Plan struct {
	Rule  Rule
	Parts Parts
}

// Plan.Label is the label that titled, for a Plan from Choose (its parts are
// trimmed): for RuleLabel the research label when it is not empty, else the
// card label; for every other rule "".
func (p Plan) Label() string {
	if p.Rule != RuleLabel {
		return ""
	}
	if p.Parts.ResearchLabel != "" {
		return p.Parts.ResearchLabel
	}
	return p.Parts.CardLabel
}

// firstPerRef keeps the first entry of each non-empty Ref; entries with an
// empty Ref are all kept.
func firstPerRef(in []Named) []Named {
	var out []Named
	seen := map[string]bool{}
	for _, n := range in {
		if n.Ref != "" {
			if seen[n.Ref] {
				continue
			}
			seen[n.Ref] = true
		}
		out = append(out, n)
	}
	return out
}

// textual is the entries that have a text, each keeping it.
type textual struct {
	Named
	text string
}

// withText drops the entries with no text, then keeps the first per ref.
func withText(in []Named) []textual {
	var kept []Named
	for _, n := range in {
		if n.Text() != "" {
			kept = append(kept, n)
		}
	}
	var out []textual
	for _, n := range firstPerRef(kept) {
		out = append(out, textual{n, n.Text()})
	}
	return out
}

// Choose applies the shared rule first: recorded name, else research label,
// else the generated matrix where the ref would stand: one subject, two
// subjects, subjects et al., card label, type at place, type, ref. The
// subjects are the people when there are any, else the organizations in name
// order (title collation, ties by lower-cased ref).
func Choose(f Facts) Plan {
	p := Parts{Own: f.Own}
	p.RecordedName = strings.TrimSpace(p.RecordedName)
	p.ResearchLabel = conclusiontitle.Label(p.ResearchLabel)
	p.CardLabel = conclusiontitle.Label(p.CardLabel)
	p.Ref = strings.TrimSpace(p.Ref)
	p.TypeKey = strings.TrimSpace(p.TypeKey)
	p.TypeOrigin = strings.TrimSpace(p.TypeOrigin)
	p.TypeLabel = strings.TrimSpace(p.TypeLabel)
	for _, n := range firstPerRef(f.People) {
		p.Subjects = append(p.Subjects, Subject{Name: n.Name})
	}
	if len(p.Subjects) == 0 {
		orgs := withText(f.Organizations)
		keys := make([][]byte, len(orgs))
		for i, o := range orgs {
			keys[i] = conclusiontitle.SortKey(o.text)
		}
		sort.Sort(byName{orgs, keys})
		for _, o := range orgs {
			p.Subjects = append(p.Subjects, Subject{Text: o.text})
		}
	}
	if places := withText(f.Places); len(places) > 0 {
		p.Place = places[0].text
	}
	switch conclusiontitle.Choose(p.RecordedName != "", p.ResearchLabel) {
	case conclusiontitle.SourceName:
		return Plan{Rule: RuleRecordedName, Parts: p}
	case conclusiontitle.SourceLabel:
		return Plan{Rule: RuleLabel, Parts: p}
	}
	switch {
	case len(p.Subjects) == 1:
		return Plan{Rule: RuleOne, Parts: p}
	case len(p.Subjects) == 2:
		return Plan{Rule: RuleCouple, Parts: p}
	case len(p.Subjects) > 2:
		return Plan{Rule: RuleEtAl, Parts: p}
	case p.CardLabel != "":
		return Plan{Rule: RuleLabel, Parts: p}
	case p.Place != "":
		return Plan{Rule: RuleTypeAtPlace, Parts: p}
	case p.TypeKey != "" || p.TypeLabel != "":
		return Plan{Rule: RuleType, Parts: p}
	default:
		return Plan{Rule: RuleRef, Parts: p}
	}
}

// byName sorts organizations by their title collation key, ties by lower-cased
// ref. It is stable in effect: equal keys and refs are the same entry.
type byName struct {
	orgs []textual
	keys [][]byte
}

func (b byName) Len() int { return len(b.orgs) }
func (b byName) Swap(i, j int) {
	b.orgs[i], b.orgs[j] = b.orgs[j], b.orgs[i]
	b.keys[i], b.keys[j] = b.keys[j], b.keys[i]
}
func (b byName) Less(i, j int) bool {
	if c := bytes.Compare(b.keys[i], b.keys[j]); c != 0 {
		return c < 0
	}
	return strings.ToLower(b.orgs[i].Ref) < strings.ToLower(b.orgs[j].Ref)
}

// MatchText is the English title a search query matches: the words of the
// Event's title for the plan's rule ("Birth of James Robins"). It is the one
// English rendering, for search only; the app draws the visible row from the
// structured plan. It is empty for a label title, which the search document's
// own text fills.
func MatchText(p Plan) string {
	typeWord := strings.TrimSpace(p.Parts.TypeLabel)
	if typeWord == "" {
		typeWord = strings.TrimSpace(p.Parts.TypeKey)
	}
	if typeWord == "" {
		typeWord = "Event"
	}
	subject := func(i int) string {
		if i >= len(p.Parts.Subjects) {
			return "unnamed person"
		}
		s := p.Parts.Subjects[i]
		if s.Name != nil {
			if form := strings.TrimSpace(s.Name.Form); form != "" {
				return form
			}
		}
		if s.Text != "" {
			return s.Text
		}
		return "unnamed person"
	}
	switch p.Rule {
	case RuleRecordedName:
		return p.Parts.RecordedName
	case RuleOne:
		return typeWord + " of " + subject(0)
	case RuleCouple:
		return typeWord + " of " + subject(0) + " and " + subject(1)
	case RuleEtAl:
		return typeWord + " of " + subject(0) + " et al."
	case RuleLabel:
		return ""
	case RuleTypeAtPlace:
		return typeWord + " at " + p.Parts.Place
	case RuleType:
		return "Unspecified " + strings.ToLower(typeWord)
	default:
		return p.Parts.Ref
	}
}
