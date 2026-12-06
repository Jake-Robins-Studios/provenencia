package conclusionsummaries_test

import (
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache/graphcachetest"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

func TestEventTitleOrganizationsAndLabels(t *testing.T) {
	c := graphcachetest.OpenCatalog(t)
	k := graphcachetest.NewCanon(t, c)
	title := func(event []byte) eventtitle.Plan {
		t.Helper()
		got, err := conclusionsummaries.EventsByIDs(c, [][]byte{event})
		if err != nil || len(got) != 1 {
			t.Fatalf("EventsByIDs: %v, %d rows", err, len(got))
		}
		return got[0].Title
	}

	t.Run("an organization with only a research label titles the event by it", func(t *testing.T) {
		org := k.Entity("organization")
		k.Label(org, "the Smith household")
		event := k.Event(vocabkey.EventType("residence"))
		join := k.OrganizationParticipation(org, event)
		k.Commit(org, event, join)
		p := title(event)
		if p.Rule != eventtitle.RuleOrganization || len(p.Parts.Organizations) != 1 || p.Parts.Organizations[0] != "the Smith household" {
			t.Fatalf("rule %s organizations %v", p.Rule, p.Parts.Organizations)
		}
	})

	t.Run("an organization's kept name wins over its label; two read as a couple, in link order", func(t *testing.T) {
		a := k.Organization("Acme")
		k.Label(a, "the firm")
		b := k.Organization("Bolt")
		event := k.Event(vocabkey.EventType("residence"))
		ja, jb := k.OrganizationParticipation(a, event), k.OrganizationParticipation(b, event)
		k.Commit(a, b, event, ja, jb)
		p := title(event)
		if p.Rule != eventtitle.RuleOrganizationCouple || len(p.Parts.Organizations) != 2 || p.Parts.Organizations[0] != "Acme" || p.Parts.Organizations[1] != "Bolt" {
			t.Fatalf("rule %s organizations %v", p.Rule, p.Parts.Organizations)
		}
	})

	t.Run("a place with only a research label titles the event by it", func(t *testing.T) {
		place := k.Entity("place")
		k.Label(place, "the home")
		event := k.Event(vocabkey.EventType("residence"))
		loc := k.Location(event, place)
		k.Commit(place, event, loc)
		p := title(event)
		if p.Rule != eventtitle.RuleTypeAtPlace || p.Parts.Place != "the home" {
			t.Fatalf("rule %s place %q", p.Rule, p.Parts.Place)
		}
	})

	t.Run("a labelled place before a named one titles the event: name and label are equal candidates", func(t *testing.T) {
		places := []conclusionsummaries.ChainedPlace{
			{Entity: canonicalentities.Entity{Label: "the home"}},
			{Entity: canonicalentities.Entity{Label: "the town"}, Names: []string{"Yorkville"}},
		}
		if got := conclusionsummaries.FirstPlaceTitle(places); got != "the home" {
			t.Fatalf("got %q, want the first place's label", got)
		}
		if got := conclusionsummaries.FirstPlaceTitle(places[1:]); got != "Yorkville" {
			t.Fatalf("got %q, want the name over the label", got)
		}
	})

	t.Run("a place with neither a name nor a label is skipped", func(t *testing.T) {
		place := k.Entity("place")
		event := k.Event(vocabkey.EventType("residence"))
		loc := k.Location(event, place)
		k.Commit(place, event, loc)
		if p := title(event); p.Rule != eventtitle.RuleType {
			t.Fatalf("rule %s place %q", p.Rule, p.Parts.Place)
		}
	})

	t.Run("an organization taking part in a residence at a labelled home in a named town reads of the organization", func(t *testing.T) {
		town := k.Entity("place")
		k.Text(town, "toponym", "Yorkville")
		home := k.Entity("place")
		k.Label(home, "the home")
		partOf := k.PartOf(home, town)
		org := k.Entity("organization")
		k.Label(org, "the Smith household")
		event := k.Event(vocabkey.EventType("residence"))
		loc := k.Location(event, home)
		join := k.OrganizationParticipation(org, event)
		k.Commit(town, home, partOf, org, event, loc, join)
		p := title(event)
		if p.Rule != eventtitle.RuleOrganization || len(p.Parts.Organizations) != 1 || p.Parts.Organizations[0] != "the Smith household" {
			t.Fatalf("rule %s organizations %v", p.Rule, p.Parts.Organizations)
		}
	})
}
