package eventtitle_test

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
)

func named(forms ...string) []eventtitle.Subject {
	var out []eventtitle.Subject
	for _, f := range forms {
		if f == "" {
			out = append(out, eventtitle.Subject{})
			continue
		}
		out = append(out, eventtitle.Subject{Name: &namevalue.Value{Form: f}})
	}
	return out
}

func TestChoose(t *testing.T) {
	tests := []struct {
		name string
		in   eventtitle.Parts
		want eventtitle.Rule
	}{
		{name: "a recorded name wins over subjects", in: eventtitle.Parts{RecordedName: "The Great Fire", Subjects: named("James Robins")}, want: eventtitle.RuleRecordedName},
		{name: "a blank recorded name does not count", in: eventtitle.Parts{RecordedName: "  ", Ref: "EVT-1"}, want: eventtitle.RuleRef},
		{name: "one subject", in: eventtitle.Parts{TypeKey: "birth", Subjects: named("James Robins")}, want: eventtitle.RuleSubject},
		{name: "an unnamed subject is still a subject", in: eventtitle.Parts{TypeKey: "birth", Subjects: named("")}, want: eventtitle.RuleSubject},
		{name: "two subjects of a marriage", in: eventtitle.Parts{TypeKey: "marriage", Subjects: named("James", "Mary")}, want: eventtitle.RuleCouple},
		{name: "two subjects of an engagement", in: eventtitle.Parts{TypeKey: "engagement", Subjects: named("James", "Mary")}, want: eventtitle.RuleCouple},
		{name: "two subjects of a residence", in: eventtitle.Parts{TypeKey: "residence", Subjects: named("A", "B")}, want: eventtitle.RuleCouple},
		{name: "two subjects of a travel", in: eventtitle.Parts{TypeKey: "travel", Subjects: named("A", "B")}, want: eventtitle.RuleCouple},
		{name: "three subjects are et al.", in: eventtitle.Parts{TypeKey: "marriage", Subjects: named("A", "B", "C")}, want: eventtitle.RuleSubjects},
		{name: "three subjects of a residence are et al.", in: eventtitle.Parts{TypeKey: "residence", Subjects: named("A", "B", "C")}, want: eventtitle.RuleSubjects},
		{name: "a research label wins over one subject", in: eventtitle.Parts{ResearchLabel: "James's baptism?", Subjects: named("James")}, want: eventtitle.RuleLabel},
		{name: "a research label wins over two subjects", in: eventtitle.Parts{ResearchLabel: "The wedding?", Subjects: named("James", "Mary")}, want: eventtitle.RuleLabel},
		{name: "a research label wins over three subjects", in: eventtitle.Parts{ResearchLabel: "The wedding?", Subjects: named("A", "B", "C")}, want: eventtitle.RuleLabel},
		{name: "a recorded name wins over the research label", in: eventtitle.Parts{RecordedName: "The Great Fire", ResearchLabel: "Grandpa's fire"}, want: eventtitle.RuleRecordedName},
		{name: "a blank research label falls through to the subject", in: eventtitle.Parts{ResearchLabel: "  ", Subjects: named("James")}, want: eventtitle.RuleSubject},
		{name: "a card label loses to a subject", in: eventtitle.Parts{CardLabel: "Grandpa's birth", Subjects: named("A")}, want: eventtitle.RuleSubject},
		{name: "a card label wins over type and place", in: eventtitle.Parts{CardLabel: "Grandpa's house fire", TypeKey: "fire", Place: "York"}, want: eventtitle.RuleLabel},
		{name: "both labels with a subject read the research label", in: eventtitle.Parts{ResearchLabel: "R", CardLabel: "C", Subjects: named("A")}, want: eventtitle.RuleLabel},
		{name: "one organization", in: eventtitle.Parts{TypeKey: "residence", Organizations: []string{"Acme"}}, want: eventtitle.RuleOrganization},
		{name: "two organizations", in: eventtitle.Parts{TypeKey: "residence", Organizations: []string{"Acme", "Bolt"}}, want: eventtitle.RuleOrganizationCouple},
		{name: "three organizations", in: eventtitle.Parts{TypeKey: "residence", Organizations: []string{"Acme", "Bolt", "Cog"}}, want: eventtitle.RuleOrganizations},
		{name: "a subject person wins over an organization", in: eventtitle.Parts{TypeKey: "residence", Subjects: named("James"), Organizations: []string{"Acme"}}, want: eventtitle.RuleSubject},
		{name: "an organization wins over a named place", in: eventtitle.Parts{TypeKey: "residence", Place: "York", Organizations: []string{"Acme"}}, want: eventtitle.RuleOrganization},
		{name: "a recorded name wins over an organization", in: eventtitle.Parts{RecordedName: "The Great Fire", Organizations: []string{"Acme"}}, want: eventtitle.RuleRecordedName},
		{name: "a research label wins over an organization", in: eventtitle.Parts{ResearchLabel: "The wedding?", Organizations: []string{"Acme"}}, want: eventtitle.RuleLabel},
		{name: "a card label loses to an organization", in: eventtitle.Parts{CardLabel: "C", Organizations: []string{"Acme"}}, want: eventtitle.RuleOrganization},
		{name: "type at place", in: eventtitle.Parts{TypeKey: "fire", TypeLabel: "Fire", Place: "York"}, want: eventtitle.RuleTypeAtPlace},
		{name: "a place with no type is still at place", in: eventtitle.Parts{Place: "York"}, want: eventtitle.RuleTypeAtPlace},
		{name: "type only", in: eventtitle.Parts{TypeLabel: "Fire"}, want: eventtitle.RuleType},
		{name: "nothing but a ref", in: eventtitle.Parts{Ref: "EVT-9ZZ02"}, want: eventtitle.RuleRef},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := eventtitle.Choose(tt.in).Rule; got != tt.want {
				t.Fatalf("got %s want %s", got, tt.want)
			}
		})
	}
	t.Run("parts are trimmed", func(t *testing.T) {
		p := eventtitle.Choose(eventtitle.Parts{TypeLabel: " Fire ", Place: " York "}).Parts
		if p.TypeLabel != "Fire" || p.Place != "York" {
			t.Fatalf("%+v", p)
		}
	})
}

func TestRuleTitleSource(t *testing.T) {
	want := map[eventtitle.Rule]conclusiontitle.Source{
		eventtitle.RuleRecordedName:       conclusiontitle.SourceName,
		eventtitle.RuleSubject:            conclusiontitle.SourceName,
		eventtitle.RuleCouple:             conclusiontitle.SourceName,
		eventtitle.RuleSubjects:           conclusiontitle.SourceName,
		eventtitle.RuleOrganization:       conclusiontitle.SourceName,
		eventtitle.RuleOrganizationCouple: conclusiontitle.SourceName,
		eventtitle.RuleOrganizations:      conclusiontitle.SourceName,
		eventtitle.RuleLabel:              conclusiontitle.SourceLabel,
		eventtitle.RuleTypeAtPlace:        conclusiontitle.SourceName,
		eventtitle.RuleType:               conclusiontitle.SourceName,
		eventtitle.RuleRef:                conclusiontitle.SourceRef,
	}
	for rule, src := range want {
		if got := rule.TitleSource(); got != src {
			t.Errorf("%s.TitleSource() = %q, want %q", rule, got, src)
		}
	}
}

func TestPlanOwnTitleSource(t *testing.T) {
	tests := []struct {
		name string
		in   eventtitle.Parts
		want conclusiontitle.Source
	}{
		{name: "a recorded name", in: eventtitle.Parts{RecordedName: "The Great Fire", ResearchLabel: "R"}, want: conclusiontitle.SourceName},
		{name: "a research label", in: eventtitle.Parts{ResearchLabel: "R", Subjects: named("Mary")}, want: conclusiontitle.SourceLabel},
		{name: "a card label alone", in: eventtitle.Parts{CardLabel: "C"}, want: conclusiontitle.SourceRef},
		{name: "one subject", in: eventtitle.Parts{Subjects: named("Mary")}, want: conclusiontitle.SourceRef},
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
		in   eventtitle.Parts
		want string
	}{
		{name: "both labels read the research label", in: eventtitle.Parts{ResearchLabel: "R", CardLabel: "C"}, want: "R"},
		{name: "a card label alone", in: eventtitle.Parts{CardLabel: "C", TypeKey: "fire"}, want: "C"},
		{name: "a recorded name leaves no label", in: eventtitle.Parts{RecordedName: "The Great Fire", ResearchLabel: "R"}, want: ""},
		{name: "the research label is trimmed", in: eventtitle.Parts{ResearchLabel: " Mother "}, want: "Mother"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := eventtitle.Choose(tt.in).Label(); got != tt.want {
				t.Fatalf("got %q want %q", got, tt.want)
			}
		})
	}
}
