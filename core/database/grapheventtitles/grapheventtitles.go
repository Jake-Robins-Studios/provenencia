// Package grapheventtitles titles and dates every Event Subject on one Evidence
// graph, from what that graph cites: the event's own event_name and
// event_type, the people its subject-role participations name, the
// organizations that take part in it, and the places its locations name. The
// rule is eventtitle's, the same one canonical Event summaries use, so a card
// and the Event it is promoted to title themselves by one matrix.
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

// eventKeys are the Property keys an Event's dating reads (vocabkey's dating
// table).
var eventKeys = vocabkey.MustDatingKeysOf(vocabkey.Event)

// dateSlot is the date of the lowest-ref Observation of one dating Property of
// one Event Subject.
type dateSlot struct {
	ref   string
	value datevalue.Value
}

// eventDates is what one Event Subject's Observations record: the lead, start
// and end date, each the lowest by observations.RefBefore, and every as-of.
type eventDates struct {
	date, start, end *dateSlot
	samples          []datevalue.Value
}

// pick keeps the lower of the held slot and a new one by observations.RefBefore.
func pick(held **dateSlot, ref string, v datevalue.Value) {
	if *held == nil || observations.RefBefore(ref, (*held).ref) {
		*held = &dateSlot{ref: ref, value: v}
	}
}

type naming struct {
	ref        string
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
	return fromStored(eg, propertyKeys(vocab), productPropertyKeys(vocab), termsOf(vocab))
}

// propertyKeys is every Property's key by id, of any origin.
func propertyKeys(vocab graphcache.Vocabulary) map[string]string {
	keys := make(map[string]string, len(vocab.Properties))
	for id, p := range vocab.PropertiesByID() {
		keys[id] = p.Key
	}
	return keys
}

// productPropertyKeys is the key of each provenencia-origin Property by id. Only
// these name a record: a researcher's Property keyed like a title Property (a
// "Toponym" field, keyed toponym) is an ordinary field (user, 2026-12-16).
func productPropertyKeys(vocab graphcache.Vocabulary) map[string]string {
	keys := make(map[string]string, len(vocab.Properties))
	for id, p := range vocab.PropertiesByID() {
		if p.Origin == vocabkey.OriginProvenencia {
			keys[id] = p.Key
		}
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
	first := readNaming(eg, productPropertyKeys(vocab), termsOf(vocab))
	out := map[string]bool{}
	for _, s := range eg.Subjects {
		if s.TypeOrigin != vocabkey.OriginProvenencia {
			continue
		}
		prop, primary := vocabkey.TitleProperty(s.TypeKey)
		if !primary {
			continue
		}
		_, named := first[key(s.ID, string(prop))]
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
// of each Subject: the lowest by observations.RefBefore, whatever the order
// the Observations arrive in. productKey holds the provenencia-origin
// Properties alone, so a researcher's Property never names.
func readNaming(eg graphcache.EvidenceGraph, productKey map[string]string, terms map[string]struct{ Key, Origin, Label string }) map[string]naming {
	first := map[string]naming{}
	for _, o := range eg.Observations {
		if o.Polarity != "positive" {
			continue
		}
		keyName := productKey[string(o.PropertyID)]
		if keyName != vocabkey.PropertyEventType && !vocabkey.IsTitleProperty(keyName) {
			continue
		}
		n := naming{ref: o.Ref, text: conclusiontitle.Label(o.Text), nameID: o.NameID}
		if t, ok := terms[string(o.TermID)]; ok {
			n.termKey, n.termOrigin, n.termText = t.Key, t.Origin, t.Label
		}
		if !conclusiontitle.Names(len(n.nameID) > 0, n.text) && n.termKey == "" {
			continue
		}
		k := key(o.SubjectID, keyName)
		if held, done := first[k]; !done || observations.RefBefore(n.ref, held.ref) {
			first[k] = n
		}
	}
	return first
}

// fromStored chooses titles from a loaded Evidence graph. Term labels are
// applied here; they are not stored on the graph. propKey is every Property's
// key, which the dating reads; productKey is the provenencia-origin ones, which
// the naming reads.
func fromStored(eg graphcache.EvidenceGraph, propKey, productKey map[string]string, terms map[string]struct{ Key, Origin, Label string }) []Title {
	events := eventsOf(eg)
	first := readNaming(eg, productKey, terms)
	dates := map[string]*eventDates{}
	for _, o := range eg.Observations {
		if o.Polarity != "positive" || len(o.Date) == 0 {
			continue
		}
		keyName := vocabkey.PropertyKey(propKey[string(o.PropertyID)])
		if !slices.Contains(eventKeys.All(), keyName) {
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
		case eventKeys.Occurrence:
			pick(&e.date, o.Ref, d)
		case eventKeys.Start:
			pick(&e.start, o.Ref, d)
		case eventKeys.End:
			pick(&e.end, o.Ref, d)
		case eventKeys.AsOf:
			e.samples = append(e.samples, d)
		}
	}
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
	return assemble(events, first, labels, eg.EventPeople, eg.EventPlaces, eg.EventOrganizations, names, dates)
}

// assemble fills each event's Facts from the graph's edges and lets
// eventtitle choose: it applies no title rule of its own. A place or an
// organization is named by its first title text, else its card label; the
// event's places are in place-ref order.
func assemble(events []titledEvent, first map[string]naming, labels map[string]string, people, places, organizations []graphcache.EvidenceEdge, names map[string]namevalue.Value, dates map[string]*eventDates) []Title {
	personProp, _ := vocabkey.TitleProperty(vocabkey.Person)
	organizationProp, _ := vocabkey.TitleProperty(vocabkey.Organization)
	placeProp, _ := vocabkey.TitleProperty(vocabkey.Place)
	textual := func(e graphcache.EvidenceEdge, prop vocabkey.PropertyKey) eventtitle.Named {
		n := eventtitle.Named{Ref: e.ToRef, Label: labels[string(e.To)]}
		if t, ok := first[key(e.To, string(prop))]; ok {
			n.Names = []string{t.text}
		}
		return n
	}
	peopleOf := map[string][]eventtitle.Named{}
	for _, e := range people {
		n := eventtitle.Named{Ref: e.ToRef}
		if t, ok := first[key(e.To, string(personProp))]; ok {
			if v, ok := names[string(t.nameID)]; ok {
				n.Name = &v
			}
		}
		peopleOf[string(e.From)] = append(peopleOf[string(e.From)], n)
	}
	places = slices.Clone(places)
	sort.SliceStable(places, func(i, j int) bool { return places[i].ToRef < places[j].ToRef })
	placesOf := map[string][]eventtitle.Named{}
	for _, e := range places {
		placesOf[string(e.From)] = append(placesOf[string(e.From)], textual(e, placeProp))
	}
	organizationsOf := map[string][]eventtitle.Named{}
	for _, e := range organizations {
		organizationsOf[string(e.From)] = append(organizationsOf[string(e.From)], textual(e, organizationProp))
	}

	out := make([]Title, 0, len(events))
	for _, e := range events {
		facts := eventtitle.Facts{
			Own:           eventtitle.Own{CardLabel: e.label, Ref: e.ref},
			People:        peopleOf[string(e.id)],
			Organizations: organizationsOf[string(e.id)],
			Places:        placesOf[string(e.id)],
		}
		if n, ok := first[key(e.id, vocabkey.PropertyEventName)]; ok {
			facts.RecordedName = n.text
		}
		if n, ok := first[key(e.id, vocabkey.PropertyEventType)]; ok {
			facts.TypeKey = n.termKey
			facts.TypeOrigin = n.termOrigin
			facts.TypeLabel = n.termText
			if facts.TypeLabel == "" {
				facts.TypeLabel = n.text
			}
		}
		t := Title{SubjectID: e.id, Plan: eventtitle.Choose(facts)}
		if d := dates[string(e.id)]; d != nil {
			t.Dating = valuecompare.DatingOf(slotValue(d.date), slotValue(d.start), slotValue(d.end), d.samples)
		}
		out = append(out, t)
	}
	return out
}

// slotValue is the date a slot holds, nil for an empty slot.
func slotValue(s *dateSlot) *datevalue.Value {
	if s == nil {
		return nil
	}
	return &s.value
}

func key(subjectID []byte, propertyKey string) string {
	return string(subjectID) + "\x00" + propertyKey
}
