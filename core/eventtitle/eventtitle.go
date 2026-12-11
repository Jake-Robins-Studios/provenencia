// Package eventtitle chooses which rule of the Event naming matrix (Spike 9
// R4, Q10) titles an Event, and the parts that rule uses. It does not make
// text: the app fills an L10n template per rule, so the matrix stays
// localizable.
//
// Canonical summaries and Evidence graph cards choose through Choose; search
// documents read the summary's plan. So each surface titles an Event the same
// way within its layer: the Conclusion side and the
// Evidence graph each have their order. The Conclusion order is recorded name,
// research label, generated title, ref. The graph order is recorded name,
// subjects, organizations, card label, type at place, type, ref.
package eventtitle

import (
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
	// RuleSubject: {Type} of {subject}.
	RuleSubject Rule = "subject"
	// RuleCouple: {Type} of {a} and {b}, for exactly two subjects.
	RuleCouple Rule = "couple"
	// RuleSubjects: {Type} of {first} et al., for three or more subjects.
	RuleSubjects Rule = "subjects"
	// RuleOrganization: {Type} of {organization}, for exactly one organization
	// and no subject person.
	RuleOrganization Rule = "organization"
	// RuleOrganizationCouple: {Type} of {a} and {b}, for exactly two organizations.
	RuleOrganizationCouple Rule = "organization_couple"
	// RuleOrganizations: {Type} of {first} et al., for three or more organizations.
	RuleOrganizations Rule = "organizations"
	// RuleLabel: the research label or the card label, whichever titled.
	RuleLabel Rule = "label"
	// RuleTypeAtPlace: {Type} at {place}; Event at {place} with no type.
	RuleTypeAtPlace Rule = "type_at_place"
	// RuleType: Unspecified {type}.
	RuleType Rule = "type"
	// RuleRef: the handle or Subject ref.
	RuleRef Rule = "ref"
)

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
	switch {
	case p.Rule == RuleRecordedName:
		return conclusiontitle.SourceName
	case p.Rule == RuleLabel && p.Parts.ResearchLabel != "":
		return conclusiontitle.SourceLabel
	default:
		return conclusiontitle.SourceRef
	}
}

// Subject is one subject-role person, in stable order. A nil Name reads as
// "unnamed person".
type Subject struct {
	Name *namevalue.Value
}

// Parts are what an Event's title can be chosen from.
type Parts struct {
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
	Subjects   []Subject
	// Organizations are the title texts of the organizations on the event
	// (each one's kept name, else its label), in stable order. They read
	// after the subject people.
	Organizations []string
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

// trimmed is texts trimmed with the blank ones dropped.
func trimmed(texts []string) []string {
	var out []string
	for _, t := range texts {
		if t = strings.TrimSpace(t); t != "" {
			out = append(out, t)
		}
	}
	return out
}

// Choose applies the shared rule first: recorded name, else research label,
// else the generated matrix where the ref would stand: one subject, two
// subjects, subjects et al., one organization, two organizations,
// organizations et al., card label, type at place, type, ref.
func Choose(p Parts) Plan {
	p.RecordedName = strings.TrimSpace(p.RecordedName)
	p.ResearchLabel = conclusiontitle.Label(p.ResearchLabel)
	p.CardLabel = conclusiontitle.Label(p.CardLabel)
	p.Ref = strings.TrimSpace(p.Ref)
	p.TypeKey = strings.TrimSpace(p.TypeKey)
	p.TypeOrigin = strings.TrimSpace(p.TypeOrigin)
	p.TypeLabel = strings.TrimSpace(p.TypeLabel)
	p.Place = strings.TrimSpace(p.Place)
	p.Organizations = trimmed(p.Organizations)
	switch conclusiontitle.Choose(p.RecordedName != "", p.ResearchLabel) {
	case conclusiontitle.SourceName:
		return Plan{Rule: RuleRecordedName, Parts: p}
	case conclusiontitle.SourceLabel:
		return Plan{Rule: RuleLabel, Parts: p}
	}
	switch {
	case len(p.Subjects) == 1:
		return Plan{Rule: RuleSubject, Parts: p}
	case len(p.Subjects) == 2:
		return Plan{Rule: RuleCouple, Parts: p}
	case len(p.Subjects) > 2:
		return Plan{Rule: RuleSubjects, Parts: p}
	case len(p.Organizations) == 1:
		return Plan{Rule: RuleOrganization, Parts: p}
	case len(p.Organizations) == 2:
		return Plan{Rule: RuleOrganizationCouple, Parts: p}
	case len(p.Organizations) > 2:
		return Plan{Rule: RuleOrganizations, Parts: p}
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
