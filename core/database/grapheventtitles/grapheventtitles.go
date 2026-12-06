// Package grapheventtitles titles and dates every Event Subject on one Evidence
// graph, from what that graph cites: the event's own event_name and
// event_type, the people its subject-role participations name, the
// organizations that take part in it, and the places its locations name. The rule is eventtitle's, the same
// one canonical Event summaries use, so a card and the Event it is promoted to title themselves by
// one matrix.
//
// It reads the loaded Evidence graph and issues no query.
package grapheventtitles

import (
	"slices"
	"sort"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/database/observations"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Title is one Event Subject's chosen title and its dating.
type Title struct {
	SubjectID []byte
	Plan      eventtitle.Plan
	Dating    valuecompare.Dating
}

// eventLead and eventPeriod are the Property keys an Event's dating reads.
var eventLead, eventPeriod = matchregistry.Default().Subject.EventPeriod()

// eventDates is what one Event Subject's Observations record: the first lead,
// start and end date and every as-of.
type eventDates struct {
	date, start, end *datevalue.Value
	samples          []datevalue.Value
}

type naming struct {
	text       string
	nameID     []byte
	termKey    string
	termOrigin string
	termText   string
}

type titledEvent struct {
	id         []byte
	ref, label string
}

// FromVocabulary is fromStored with the property keys and terms read from the
// catalog's vocabulary: the one converter between the two.
func FromVocabulary(eg graphcache.EvidenceGraph, vocab graphcache.Vocabulary) []Title {
	return fromStored(eg, propertyKeys(vocab), termsOf(vocab))
}

func propertyKeys(vocab graphcache.Vocabulary) map[string]string {
	keys := make(map[string]string, len(vocab.Properties))
	for id, p := range vocab.PropertiesByID() {
		keys[id] = p.Key
	}
	return keys
}

func termsOf(vocab graphcache.Vocabulary) map[string]struct{ Key, Origin, Label string } {
	terms := make(map[string]struct{ Key, Origin, Label string }, len(vocab.Terms))
	for id, t := range vocab.TermsByID() {
		terms[id] = struct{ Key, Origin, Label string }{Key: t.Key, Origin: t.Origin, Label: t.Label}
	}
	return terms
}

// NamedSubjects is the Subjects of the graph that name their handle, by Subject
// id: a Subject whose first positive Observation of its kind's title Property
// names (a Place by its first toponym). An Event is named by its event name
// alone; a title composed from its type, people or place does not count, so
// Promote still asks for a research label (user, 2026-12-05). Promote asks
// where a Subject is not named. It reads the loaded graph and issues no query.
func NamedSubjects(eg graphcache.EvidenceGraph, vocab graphcache.Vocabulary) map[string]bool {
	first, toponyms := readNaming(eg, propertyKeys(vocab), termsOf(vocab))
	out := map[string]bool{}
	for _, s := range eg.Subjects {
		if s.TypeOrigin != vocabkey.OriginProvenencia {
			continue
		}
		prop, primary := vocabkey.TitleProperty(s.TypeKey)
		if !primary {
			continue
		}
		var named bool
		switch s.TypeKey {
		case vocabkey.Place:
			named = observations.FirstText(toponyms[string(s.ID)]) != ""
		default:
			_, named = first[key(s.ID, string(prop))]
		}
		out[string(s.ID)] = named
	}
	return out
}

// eventsOf is the graph's Event Subjects by ref, each with its card label.
func eventsOf(eg graphcache.EvidenceGraph) []titledEvent {
	var events []titledEvent
	for _, s := range eg.Subjects {
		if s.TypeKey != vocabkey.Event || s.TypeOrigin != vocabkey.OriginProvenencia {
			continue
		}
		events = append(events, titledEvent{id: s.ID, ref: s.Ref, label: s.Label})
	}
	sort.Slice(events, func(i, j int) bool { return events[i].ref < events[j].ref })
	return events
}

// readNaming is the first usable positive Observation of each naming Property
// of each Subject, and the toponym records of each Place.
func readNaming(eg graphcache.EvidenceGraph, propKey map[string]string, terms map[string]struct{ Key, Origin, Label string }) (map[string]naming, map[string][]observations.TextRecord) {
	first := map[string]naming{}
	toponyms := map[string][]observations.TextRecord{}
	for _, o := range eg.Observations {
		if o.Polarity != "positive" {
			continue
		}
		keyName := propKey[string(o.PropertyID)]
		if keyName != vocabkey.PropertyEventType && !vocabkey.IsTitleProperty(keyName) {
			continue
		}
		if keyName == vocabkey.PropertyToponym {
			toponyms[string(o.SubjectID)] = append(toponyms[string(o.SubjectID)], observations.TextRecord{Ref: o.Ref, Polarity: o.Polarity, Text: o.Text})
			continue
		}
		n := naming{text: conclusiontitle.Label(o.Text), nameID: o.NameID}
		if t, ok := terms[string(o.TermID)]; ok {
			n.termKey, n.termOrigin, n.termText = t.Key, t.Origin, t.Label
		}
		usable := conclusiontitle.Names(len(n.nameID) > 0, n.text) || n.termKey != ""
		k := key(o.SubjectID, keyName)
		if _, done := first[k]; usable && !done {
			first[k] = n
		}
	}
	return first, toponyms
}

func firstToponyms(toponyms map[string][]observations.TextRecord) map[string]string {
	out := make(map[string]string, len(toponyms))
	for id, records := range toponyms {
		out[id] = observations.FirstText(records)
	}
	return out
}

// fromStored chooses titles from a loaded Evidence graph. Term labels are
// applied here; they are not stored on the graph.
func fromStored(eg graphcache.EvidenceGraph, propKey map[string]string, terms map[string]struct{ Key, Origin, Label string }) []Title {
	events := eventsOf(eg)
	first, toponyms := readNaming(eg, propKey, terms)
	dates := map[string]*eventDates{}
	for _, o := range eg.Observations {
		if o.Polarity != "positive" || len(o.Date) == 0 {
			continue
		}
		keyName := vocabkey.PropertyKey(propKey[string(o.PropertyID)])
		if keyName != eventLead && keyName != eventPeriod.Start && keyName != eventPeriod.End && keyName != eventPeriod.Samples {
			continue
		}
		d, err := valuecodec.UnmarshalDate(o.Date)
		if err != nil {
			continue
		}
		e := dates[string(o.SubjectID)]
		if e == nil {
			e = &eventDates{}
			dates[string(o.SubjectID)] = e
		}
		switch keyName {
		case eventLead:
			if e.date == nil {
				e.date = &d
			}
		case eventPeriod.Start:
			if e.start == nil {
				e.start = &d
			}
		case eventPeriod.End:
			if e.end == nil {
				e.end = &d
			}
		case eventPeriod.Samples:
			e.samples = append(e.samples, d)
		}
	}
	places := slices.Clone(eg.EventPlaces)
	names := map[string]namevalue.Value{}
	for _, o := range eg.Observations {
		if len(o.Name) == 0 || len(o.NameID) == 0 {
			continue
		}
		n, err := valuecodec.UnmarshalName(o.Name)
		if err != nil {
			continue
		}
		names[string(o.NameID)] = n
	}
	labels := make(map[string]string, len(eg.Subjects))
	for _, s := range eg.Subjects {
		labels[string(s.ID)] = s.Label
	}
	return assemble(events, first, firstToponyms(toponyms), labels, eg.EventPeople, places, slices.Clone(eg.EventOrganizations), names, dates)
}

// titleText is a place's or an organization's part of a title: its first kept
// name, else its card label, else "".
func titleText(name, label string) string {
	if name != "" {
		return name
	}
	return conclusiontitle.Label(label)
}

func assemble(events []titledEvent, first map[string]naming, placeNames, labels map[string]string, people, places, organizations []graphcache.EvidenceEdge, names map[string]namevalue.Value, dates map[string]*eventDates) []Title {
	peopleOf := map[string][]eventtitle.Subject{}
	seen := map[string]bool{}
	for _, e := range people {
		pair := string(e.From) + "\x00" + string(e.To)
		if seen[pair] {
			continue
		}
		seen[pair] = true
		var subject eventtitle.Subject
		if n, ok := first[key(e.To, vocabkey.PropertyName)]; ok {
			if v, ok := names[string(n.nameID)]; ok {
				subject.Name = &v
			}
		}
		peopleOf[string(e.From)] = append(peopleOf[string(e.From)], subject)
	}
	// A place's name is its first toponym (observations.FirstText), else its
	// card label; the event's place is the first one with either, by place ref.
	sort.SliceStable(places, func(i, j int) bool { return places[i].ToRef < places[j].ToRef })
	placeOf := map[string]string{}
	for _, e := range places {
		if _, done := placeOf[string(e.From)]; done {
			continue
		}
		if name := titleText(placeNames[string(e.To)], labels[string(e.To)]); name != "" {
			placeOf[string(e.From)] = name
		}
	}
	// An organization's text is its first organization_name, else its card
	// label; an event's organizations are in organization-ref order.
	sort.SliceStable(organizations, func(i, j int) bool { return organizations[i].ToRef < organizations[j].ToRef })
	organizationsOf := map[string][]string{}
	listed := map[string]bool{}
	for _, e := range organizations {
		pair := string(e.From) + "\x00" + string(e.To)
		if listed[pair] {
			continue
		}
		listed[pair] = true
		var name string
		if n, ok := first[key(e.To, vocabkey.PropertyOrganizationName)]; ok {
			name = n.text
		}
		if text := titleText(name, labels[string(e.To)]); text != "" {
			organizationsOf[string(e.From)] = append(organizationsOf[string(e.From)], text)
		}
	}

	out := make([]Title, 0, len(events))
	for _, e := range events {
		parts := eventtitle.Parts{
			CardLabel:     e.label,
			Ref:           e.ref,
			Subjects:      peopleOf[string(e.id)],
			Place:         placeOf[string(e.id)],
			Organizations: organizationsOf[string(e.id)],
		}
		if n, ok := first[key(e.id, vocabkey.PropertyEventName)]; ok {
			parts.RecordedName = n.text
		}
		if n, ok := first[key(e.id, vocabkey.PropertyEventType)]; ok {
			parts.TypeKey = n.termKey
			parts.TypeOrigin = n.termOrigin
			parts.TypeLabel = n.termText
			if parts.TypeLabel == "" {
				parts.TypeLabel = n.text
			}
		}
		t := Title{SubjectID: e.id, Plan: eventtitle.Choose(parts)}
		if d := dates[string(e.id)]; d != nil {
			t.Dating = valuecompare.DatingOf(d.date, d.start, d.end, d.samples)
		}
		out = append(out, t)
	}
	return out
}

func key(subjectID []byte, propertyKey string) string {
	return string(subjectID) + "\x00" + propertyKey
}
