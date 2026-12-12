package eventtitle_test

import (
	"fmt"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
)

// people is one subject person per form, each with its own ref; "" is a person
// with no name.
func people(forms ...string) []eventtitle.Named {
	var out []eventtitle.Named
	for i, f := range forms {
		n := eventtitle.Named{Ref: fmt.Sprintf("PER-%d", i)}
		if f != "" {
			n.Name = &namevalue.Value{Form: f}
		}
		out = append(out, n)
	}
	return out
}

// orgs is one organization per text, each with its own ref.
func orgs(texts ...string) []eventtitle.Named {
	var out []eventtitle.Named
	for i, t := range texts {
		out = append(out, eventtitle.Named{Ref: fmt.Sprintf("ORG-%d", i), Names: []string{t}})
	}
	return out
}

func place(text string) []eventtitle.Named {
	return []eventtitle.Named{{Ref: "PLC-1", Names: []string{text}}}
}

func TestChoose(t *testing.T) {
	tests := []struct {
		name string
		in   eventtitle.Facts
		want eventtitle.Rule
	}{
		{name: "a recorded name wins over subjects", in: eventtitle.Facts{Own: eventtitle.Own{RecordedName: "The Great Fire"}, People: people("James Robins")}, want: eventtitle.RuleRecordedName},
		{name: "a blank recorded name does not count", in: eventtitle.Facts{Own: eventtitle.Own{RecordedName: "  ", Ref: "EVT-1"}}, want: eventtitle.RuleRef},
		{name: "one subject", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "birth"}, People: people("James Robins")}, want: eventtitle.RuleOne},
		{name: "an unnamed subject is still a subject", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "birth"}, People: people("")}, want: eventtitle.RuleOne},
		{name: "a person with a label and no name is one, unnamed", in: eventtitle.Facts{People: []eventtitle.Named{{Ref: "PER-1", Label: "Mother"}}}, want: eventtitle.RuleOne},
		{name: "two subjects of a marriage", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "marriage"}, People: people("James", "Mary")}, want: eventtitle.RuleCouple},
		{name: "two subjects of a residence", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "residence"}, People: people("A", "B")}, want: eventtitle.RuleCouple},
		{name: "three subjects are et al.", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "marriage"}, People: people("A", "B", "C")}, want: eventtitle.RuleEtAl},
		{name: "a research label wins over one subject", in: eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "James's baptism?"}, People: people("James")}, want: eventtitle.RuleLabel},
		{name: "a research label wins over three subjects", in: eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "The wedding?"}, People: people("A", "B", "C")}, want: eventtitle.RuleLabel},
		{name: "a recorded name wins over the research label", in: eventtitle.Facts{Own: eventtitle.Own{RecordedName: "The Great Fire", ResearchLabel: "Grandpa's fire"}}, want: eventtitle.RuleRecordedName},
		{name: "a blank research label falls through to the subject", in: eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "  "}, People: people("James")}, want: eventtitle.RuleOne},
		{name: "a card label loses to a subject", in: eventtitle.Facts{Own: eventtitle.Own{CardLabel: "Grandpa's birth"}, People: people("A")}, want: eventtitle.RuleOne},
		{name: "a card label wins over type and place", in: eventtitle.Facts{Own: eventtitle.Own{CardLabel: "Grandpa's house fire", TypeKey: "fire"}, Places: place("York")}, want: eventtitle.RuleLabel},
		{name: "both labels with a subject read the research label", in: eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "R", CardLabel: "C"}, People: people("A")}, want: eventtitle.RuleLabel},
		{name: "one organization", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "residence"}, Organizations: orgs("Acme")}, want: eventtitle.RuleOne},
		{name: "two organizations", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "residence"}, Organizations: orgs("Acme", "Bolt")}, want: eventtitle.RuleCouple},
		{name: "three organizations", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "residence"}, Organizations: orgs("Acme", "Bolt", "Cog")}, want: eventtitle.RuleEtAl},
		{name: "a person wins over an organization", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "residence"}, People: people("James"), Organizations: orgs("Acme", "Bolt")}, want: eventtitle.RuleOne},
		{name: "organizations with no text and one named is one", in: eventtitle.Facts{Organizations: []eventtitle.Named{{Ref: "ORG-1"}, {Ref: "ORG-2"}, {Ref: "ORG-3", Names: []string{"Acme"}}}}, want: eventtitle.RuleOne},
		{name: "an organization wins over a named place", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "residence"}, Places: place("York"), Organizations: orgs("Acme")}, want: eventtitle.RuleOne},
		{name: "a recorded name wins over an organization", in: eventtitle.Facts{Own: eventtitle.Own{RecordedName: "The Great Fire"}, Organizations: orgs("Acme")}, want: eventtitle.RuleRecordedName},
		{name: "a research label wins over an organization", in: eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "The wedding?"}, Organizations: orgs("Acme")}, want: eventtitle.RuleLabel},
		{name: "a card label loses to an organization", in: eventtitle.Facts{Own: eventtitle.Own{CardLabel: "C"}, Organizations: orgs("Acme")}, want: eventtitle.RuleOne},
		{name: "type at place", in: eventtitle.Facts{Own: eventtitle.Own{TypeKey: "fire", TypeLabel: "Fire"}, Places: place("York")}, want: eventtitle.RuleTypeAtPlace},
		{name: "a place with no type is still at place", in: eventtitle.Facts{Places: place("York")}, want: eventtitle.RuleTypeAtPlace},
		{name: "type only", in: eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Fire"}}, want: eventtitle.RuleType},
		{name: "nothing but a ref", in: eventtitle.Facts{Own: eventtitle.Own{Ref: "EVT-9ZZ02"}}, want: eventtitle.RuleRef},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := eventtitle.Choose(tt.in).Rule; got != tt.want {
				t.Fatalf("got %s want %s", got, tt.want)
			}
		})
	}
	t.Run("parts are trimmed", func(t *testing.T) {
		p := eventtitle.Choose(eventtitle.Facts{Own: eventtitle.Own{TypeLabel: " Fire "}, Places: place(" York ")}).Parts
		if p.TypeLabel != "Fire" || p.Place != "York" {
			t.Fatalf("%+v", p)
		}
	})
	t.Run("a person with a label and no name has neither", func(t *testing.T) {
		p := eventtitle.Choose(eventtitle.Facts{People: []eventtitle.Named{{Ref: "PER-1", Label: "Mother"}}}).Parts
		if len(p.Subjects) != 1 || p.Subjects[0].Name != nil || p.Subjects[0].Text != "" {
			t.Fatalf("%+v", p.Subjects)
		}
	})
}

func subjectTexts(p eventtitle.Plan) []string {
	var out []string
	for _, s := range p.Parts.Subjects {
		if s.Name != nil {
			out = append(out, s.Name.Form)
		} else {
			out = append(out, s.Text)
		}
	}
	return out
}

func TestChooseOrdersOrganizationsByName(t *testing.T) {
	named := func(ref, name string) eventtitle.Named {
		if name == "" {
			return eventtitle.Named{Ref: ref}
		}
		return eventtitle.Named{Ref: ref, Names: []string{name}}
	}
	tests := []struct {
		name string
		in   []eventtitle.Named
		want []string
		rule eventtitle.Rule
	}{
		{"name order, one per ref", []eventtitle.Named{named("ORG-A", "Bolt"), named("ORG-B", "Émile"), named("ORG-C", "acme"), named("ORG-B", "Émile")}, []string{"acme", "Bolt", "Émile"}, eventtitle.RuleEtAl},
		{"ties break by lower-cased ref", []eventtitle.Named{named("ORG-B", "Smith"), named("ORG-A", "smith")}, []string{"smith", "Smith"}, eventtitle.RuleCouple},
		{"the first entry with text is kept", []eventtitle.Named{named("ORG-A", ""), named("ORG-A", "Acme")}, []string{"Acme"}, eventtitle.RuleOne},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			plan := eventtitle.Choose(eventtitle.Facts{Organizations: tt.in})
			if got := subjectTexts(plan); fmt.Sprint(got) != fmt.Sprint(tt.want) {
				t.Fatalf("subjects %v, want %v", got, tt.want)
			}
			if plan.Rule != tt.rule {
				t.Fatalf("rule %s, want %s", plan.Rule, tt.rule)
			}
		})
	}
	t.Run("people keep their order, one per ref", func(t *testing.T) {
		in := []eventtitle.Named{
			{Ref: "PER-B", Name: &namevalue.Value{Form: "Bea"}},
			{Ref: "PER-A", Name: &namevalue.Value{Form: "Al"}},
			{Ref: "PER-B", Name: &namevalue.Value{Form: "Bea"}},
		}
		plan := eventtitle.Choose(eventtitle.Facts{People: in})
		if got := subjectTexts(plan); fmt.Sprint(got) != "[Bea Al]" || plan.Rule != eventtitle.RuleCouple {
			t.Fatalf("%v %s", got, plan.Rule)
		}
	})
}

func TestNamedText(t *testing.T) {
	tests := []struct {
		name string
		in   eventtitle.Named
		want string
	}{
		{"first non-blank name", eventtitle.Named{Names: []string{" ", "Acme"}, Label: "the firm"}, "Acme"},
		{"label trimmed", eventtitle.Named{Label: " the firm "}, "the firm"},
		{"neither", eventtitle.Named{Names: []string{" "}, Label: " "}, ""},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := tt.in.Text(); got != tt.want {
				t.Fatalf("got %q want %q", got, tt.want)
			}
		})
	}
	t.Run("an organization with no text is dropped", func(t *testing.T) {
		plan := eventtitle.Choose(eventtitle.Facts{Organizations: []eventtitle.Named{{Ref: "ORG-1"}}})
		if len(plan.Parts.Subjects) != 0 {
			t.Fatalf("%+v", plan.Parts.Subjects)
		}
	})
	t.Run("a place's label titles it", func(t *testing.T) {
		got := eventtitle.Choose(eventtitle.Facts{Places: []eventtitle.Named{{Ref: "P1", Label: "the home"}, {Ref: "P2", Names: []string{"Yorkville"}}}}).Parts.Place
		if got != "the home" {
			t.Fatalf("got %q", got)
		}
	})
	t.Run("a place with no text is skipped", func(t *testing.T) {
		got := eventtitle.Choose(eventtitle.Facts{Places: []eventtitle.Named{{Ref: "P1"}, {Ref: "P2", Names: []string{"Yorkville"}}}}).Parts.Place
		if got != "Yorkville" {
			t.Fatalf("got %q", got)
		}
	})
}

func TestMatchText(t *testing.T) {
	jm := people("James", "Mary")
	tests := []struct {
		name string
		in   eventtitle.Facts
		want string
	}{
		{"one person", eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Birth"}, People: people("James")}, "Birth of James"},
		{"couple of people", eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Marriage"}, People: jm}, "Marriage of James and Mary"},
		{"couple with another type", eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Engagement"}, People: jm}, "Engagement of James and Mary"},
		{"type only by key", eventtitle.Facts{Own: eventtitle.Own{TypeKey: "fire"}}, "Unspecified fire"},
		{"couple of organizations", eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Residence"}, Organizations: orgs("Bolt", "Acme")}, "Residence of Acme and Bolt"},
		{"organizations et al.", eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Residence"}, Organizations: orgs("Acme", "Bolt", "Cog")}, "Residence of Acme et al."},
		{"unnamed person", eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Birth"}, People: people("")}, "Birth of unnamed person"},
		{"research label", eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "The wedding?"}}, ""},
		{"type at place", eventtitle.Facts{Own: eventtitle.Own{TypeLabel: "Fire", CardLabel: ""}, Places: place("York")}, "Fire at York"},
		{"no type at place", eventtitle.Facts{Places: place("York")}, "Event at York"},
		{"recorded name", eventtitle.Facts{Own: eventtitle.Own{RecordedName: "The Great Fire"}}, "The Great Fire"},
		{"ref only", eventtitle.Facts{Own: eventtitle.Own{Ref: "EVT-1"}}, "EVT-1"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := eventtitle.MatchText(eventtitle.Choose(tt.in)); got != tt.want {
				t.Fatalf("got %q want %q", got, tt.want)
			}
		})
	}
}

func TestRuleTitleSource(t *testing.T) {
	want := map[eventtitle.Rule]conclusiontitle.Source{
		eventtitle.RuleRecordedName: conclusiontitle.SourceName,
		eventtitle.RuleOne:          conclusiontitle.SourceName,
		eventtitle.RuleCouple:       conclusiontitle.SourceName,
		eventtitle.RuleEtAl:         conclusiontitle.SourceName,
		eventtitle.RuleLabel:        conclusiontitle.SourceLabel,
		eventtitle.RuleTypeAtPlace:  conclusiontitle.SourceName,
		eventtitle.RuleType:         conclusiontitle.SourceName,
		eventtitle.RuleRef:          conclusiontitle.SourceRef,
	}
	if len(want) != len(eventtitle.Rules()) {
		t.Fatalf("Rules() has %d rules, want %d", len(eventtitle.Rules()), len(want))
	}
	for _, rule := range eventtitle.Rules() {
		src, ok := want[rule]
		if !ok {
			t.Errorf("rule %s has no expected source", rule)
			continue
		}
		if got := rule.TitleSource(); got != src {
			t.Errorf("%s.TitleSource() = %q, want %q", rule, got, src)
		}
	}
}

func TestPlanOwnTitleSource(t *testing.T) {
	tests := []struct {
		name string
		in   eventtitle.Facts
		want conclusiontitle.Source
	}{
		{name: "a recorded name", in: eventtitle.Facts{Own: eventtitle.Own{RecordedName: "The Great Fire", ResearchLabel: "R"}}, want: conclusiontitle.SourceName},
		{name: "a research label", in: eventtitle.Facts{Own: eventtitle.Own{ResearchLabel: "R"}, People: people("Mary")}, want: conclusiontitle.SourceLabel},
		{name: "a card label alone", in: eventtitle.Facts{Own: eventtitle.Own{CardLabel: "C"}}, want: conclusiontitle.SourceRef},
		{name: "one subject", in: eventtitle.Facts{People: people("Mary")}, want: conclusiontitle.SourceRef},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := eventtitle.Choose(tt.in).OwnTitleSource(); got != tt.want {
				t.Errorf("OwnTitleSource() = %q, want %q", got, tt.want)
			}
		})
	}
}

func TestPlanLabel(t *testing.T) {
	tests := []struct {
		name string
		in   eventtitle.Own
		want string
	}{
		{name: "both labels read the research label", in: eventtitle.Own{ResearchLabel: "R", CardLabel: "C"}, want: "R"},
		{name: "a card label alone", in: eventtitle.Own{CardLabel: "C", TypeKey: "fire"}, want: "C"},
		{name: "a recorded name leaves no label", in: eventtitle.Own{RecordedName: "The Great Fire", ResearchLabel: "R"}, want: ""},
		{name: "the research label is trimmed", in: eventtitle.Own{ResearchLabel: " Mother "}, want: "Mother"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := eventtitle.Choose(eventtitle.Facts{Own: tt.in}).Label(); got != tt.want {
				t.Fatalf("got %q want %q", got, tt.want)
			}
		})
	}
}
