package handlers

import (
	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusiondetails"
	"github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	"github.com/Jake-Robins-Studios/provenencia/core/database/files"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"google.golang.org/protobuf/proto"
)

func ListPersonSummaries(in []byte) ([]byte, error) {
	var req engine.ListPersonSummariesRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("list_person_summaries", err)
	}
	out := &engine.ListPersonSummariesResponse{}
	err := withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		ids, err := parseIDs(req.GetEntityIds())
		if err != nil {
			return err
		}
		var summaries []conclusionsummaries.PersonSummary
		if len(ids) > 0 {
			summaries, err = conclusionsummaries.ListPersonsOf(c, ids)
		} else {
			summaries, err = conclusionsummaries.ListPersons(c)
		}
		if err != nil {
			return err
		}
		paths, err := picturePaths(c, summaries, func(h conclusionsummaries.PersonSummary) []byte { return h.PictureImageFileID })
		if err != nil {
			return err
		}
		for _, h := range summaries {
			p := personSummaryProto(h, paths)
			p.ListKey = listKeyProto(h.ListKey)
			out.Summaries = append(out.Summaries, p)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// picturePaths resolves the lead picture of each row to its objects/… path in
// one files.RelPaths call, keyed by image File; image reads a row's image File
// (empty when it has none).
func picturePaths[S any](c *database.Catalog, rows []S, image func(S) []byte) (map[string]string, error) {
	var ids [][]byte
	for _, r := range rows {
		if id := image(r); len(id) > 0 {
			ids = append(ids, id)
		}
	}
	return files.RelPaths(c, ids)
}

// conclusionKind is what the wire does for one primary kind's summary.
type conclusionKind struct {
	// wire maps the kind's row, with paths from files.RelPaths, to its case of
	// the ConclusionSummary oneof. It returns nil when row is another kind's.
	wire func(row conclusionsummaries.Row, paths map[string]string) *engine.ConclusionSummary
	// prepare adds the kind's detail extras to out and returns the row to wire;
	// nil when the kind has none.
	prepare func(c *database.Catalog, d conclusiondetails.Detail, out *engine.ConclusionDetail, row conclusionsummaries.Row, inputs *graphcache.PageInputs) (conclusionsummaries.Row, error)
}

// summaryByKind holds each primary kind's wire entry. TestSummaryByKindIsBuilt
// holds its keys to the kinds with a wire layer.
var summaryByKind = map[string]conclusionKind{
	vocabkey.Person: {
		wire: func(row conclusionsummaries.Row, paths map[string]string) *engine.ConclusionSummary {
			p, ok := row.(conclusionsummaries.PersonSummary)
			if !ok {
				return nil
			}
			return &engine.ConclusionSummary{Kind: &engine.ConclusionSummary_Person{Person: personSummaryProto(p, paths)}}
		},
		prepare: func(c *database.Catalog, d conclusiondetails.Detail, out *engine.ConclusionDetail, row conclusionsummaries.Row, inputs *graphcache.PageInputs) (conclusionsummaries.Row, error) {
			rows, err := conclusiondetails.PersonDerivedRows(c, d.Entity.ID, inputs)
			if err != nil {
				return nil, err
			}
			out.DerivedRows = derivedRowsProto(rows)
			return row, nil
		},
	},
	vocabkey.Event: {
		wire: func(row conclusionsummaries.Row, paths map[string]string) *engine.ConclusionSummary {
			e, ok := row.(conclusionsummaries.EventSummary)
			if !ok {
				return nil
			}
			return &engine.ConclusionSummary{Kind: &engine.ConclusionSummary_Event{Event: eventSummaryProto(e, paths)}}
		},
	},
	vocabkey.Place: {
		wire: func(row conclusionsummaries.Row, paths map[string]string) *engine.ConclusionSummary {
			p, ok := row.(conclusionsummaries.PlaceSummary)
			if !ok {
				return nil
			}
			return &engine.ConclusionSummary{Kind: &engine.ConclusionSummary_Place{Place: placeSummaryProto(p, paths)}}
		},
		prepare: func(c *database.Catalog, d conclusiondetails.Detail, out *engine.ConclusionDetail, row conclusionsummaries.Row, inputs *graphcache.PageInputs) (conclusionsummaries.Row, error) {
			p, ok := row.(conclusionsummaries.PlaceSummary)
			if !ok {
				return nil, nil
			}
			if err := conclusionsummaries.AttachPlaceRelationships(c, &p, inputs); err != nil {
				return nil, err
			}
			return p, nil
		},
	},
	vocabkey.Organization: {
		wire: func(row conclusionsummaries.Row, _ map[string]string) *engine.ConclusionSummary {
			o, ok := row.(conclusionsummaries.OrganizationSummary)
			if !ok {
				return nil
			}
			return &engine.ConclusionSummary{Kind: &engine.ConclusionSummary_Organization{Organization: organizationSummaryProto(o)}}
		},
	},
}

// conclusionSummaryProto wraps the summary of the handle id of the given kind,
// nil when the kind has no wire entry or that id was not read. paths maps a
// lead picture's image File to its objects/… path (files.RelPaths); a nil map
// leaves the path empty.
func conclusionSummaryProto(s conclusionsummaries.Summaries, kind string, id []byte, paths map[string]string) *engine.ConclusionSummary {
	entry, ok := summaryByKind[kind]
	if !ok {
		return nil
	}
	row, ok := s.Row(kind, id)
	if !ok {
		return nil
	}
	return entry.wire(row, paths)
}

// personSummaryProto maps h to the wire; paths gives its lead picture's objects/…
// path (picturePaths), and a nil map leaves it empty.
func personSummaryProto(h conclusionsummaries.PersonSummary, paths map[string]string) *engine.PersonSummary {
	ph := &engine.PersonSummary{
		PictureImageRelPath: paths[string(h.PictureImageFileID)],
		Entity:              canonicalEntityProto(h.Entity),
		NameValueCount:      int32(h.NameValueCount),
		TitleSource:         titleSourceWire[h.TitleSource()],
		UpdatedRevision:     h.Updated.Revision,
		UpdatedAt:           h.Updated.At,
	}
	if h.Name != nil {
		ph.Name = valuecodec.NameToProto(*h.Name)
	}
	ph.Birth = lifeFactsProto(h.Birth)
	ph.Death = lifeFactsProto(h.Death)
	ph.Gender = termFactsProto(h.Gender)
	ph.SexAtBirth = termFactsProto(h.SexAtBirth)
	return ph
}

// listKeyProto is a list row's key on the wire.
func listKeyProto(k conclusionsummaries.ListKey) *engine.ListKey {
	return &engine.ListKey{Last: k.Last, Primary: k.Primary, Ref: k.Ref}
}

// termProto is the one Go mapper of a summary term onto the wire; nil gives nil.
func termProto(t *conclusionsummaries.Term) *engine.ConclusionTerm {
	if t == nil {
		return nil
	}
	return &engine.ConclusionTerm{
		Id:     database.UUIDString(t.ID),
		Key:    t.Key,
		Origin: t.Origin,
		Label:  t.Label,
	}
}

// termsProto maps terms in order with termProto; no terms gives nil.
func termsProto(ts []conclusionsummaries.Term) []*engine.ConclusionTerm {
	var out []*engine.ConclusionTerm
	for i := range ts {
		out = append(out, termProto(&ts[i]))
	}
	return out
}

func termFactsProto(f conclusionsummaries.TermFacts) *engine.TermFacts {
	return &engine.TermFacts{Term: termProto(f.Term), Count: int32(f.Count), PropertyLabel: f.PropertyLabel}
}

func lifeFactsProto(life conclusionsummaries.LifeFacts) *engine.LifeFacts {
	out := &engine.LifeFacts{DateCount: int32(life.DateCount), EventCount: int32(life.EventCount)}
	if life.Event != nil {
		out.Event = canonicalEntityProto(*life.Event)
	}
	if life.Date != nil {
		out.Date = valuecodec.DateToProto(*life.Date)
	}
	for _, p := range life.Places {
		out.Places = append(out.Places, chainedPlaceProto(p))
	}
	return out
}

func chainedPlaceProto(p conclusionsummaries.ChainedPlace) *engine.ChainedPlace {
	return &engine.ChainedPlace{
		Entity:               canonicalEntityProto(p.Entity),
		Names:                append([]string(nil), p.Names...),
		Parents:              append([]string(nil), p.Parents...),
		ParentsAreCandidates: p.ParentsAreCandidates,
		TitleSource:          titleSourceWire[p.TitleSource()],
	}
}

func ListEventSummaries(in []byte) ([]byte, error) {
	var req engine.ListEventSummariesRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("list_event_summaries", err)
	}
	out := &engine.ListEventSummariesResponse{}
	err := withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		ids, err := parseIDs(req.GetEntityIds())
		if err != nil {
			return err
		}
		var summaries []conclusionsummaries.EventSummary
		if len(ids) > 0 {
			summaries, err = conclusionsummaries.ListEventsOf(c, ids)
		} else {
			summaries, err = conclusionsummaries.ListEvents(c)
		}
		if err != nil {
			return err
		}
		paths, err := picturePaths(c, summaries, func(h conclusionsummaries.EventSummary) []byte { return h.PictureImageFileID })
		if err != nil {
			return err
		}
		for _, h := range summaries {
			p := eventSummaryProto(h, paths)
			p.ListKey = listKeyProto(h.ListKey)
			out.Summaries = append(out.Summaries, p)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// eventSummaryProto maps h to the wire; paths gives its lead picture's objects/…
// path (picturePaths), and a nil map leaves it empty.
func eventSummaryProto(h conclusionsummaries.EventSummary, paths map[string]string) *engine.EventSummary {
	eh := &engine.EventSummary{
		PictureImageRelPath: paths[string(h.PictureImageFileID)],
		Entity:              canonicalEntityProto(h.Entity),
		EventName:           h.EventName,
		EventNameCount:      int32(h.EventNameCount),
		EventTypeCount:      int32(h.Type.Count),
		TitleSource:         titleSourceWire[h.TitleSource()],
		UpdatedRevision:     h.Updated.Revision,
		UpdatedAt:           h.Updated.At,
	}
	eh.EventType = termProto(h.Type.Term)
	for _, s := range h.Subjects {
		sub := &engine.EventSubject{
			Entity:         canonicalEntityProto(s.Entity),
			NameValueCount: int32(s.NameValueCount),
		}
		if s.Name != nil {
			sub.Name = valuecodec.NameToProto(*s.Name)
		}
		eh.Subjects = append(eh.Subjects, sub)
	}
	for _, p := range h.Places {
		eh.Places = append(eh.Places, chainedPlaceProto(p))
	}
	eh.Title = eventTitleProto(h.Title)
	eh.Dating = eventDatingProto(h.Dating)
	eh.DatingProperties = eventDatingPropertiesProto(h.DatingProperties)
	return eh
}

var eventDatingKinds = map[valuecompare.DatingKind]engine.EventDatingKind{
	valuecompare.DatingOccurrence: engine.EventDatingKind_EVENT_DATING_KIND_OCCURRENCE,
	valuecompare.DatingSpan:       engine.EventDatingKind_EVENT_DATING_KIND_SPAN,
	valuecompare.DatingAsOf:       engine.EventDatingKind_EVENT_DATING_KIND_AS_OF,
}

// eventDatingProto maps an event's dating to the wire; the kind of no dating is
// UNSPECIFIED.
func eventDatingProto(d valuecompare.Dating) *engine.EventDating {
	out := &engine.EventDating{Kind: eventDatingKinds[d.Kind], OpenLow: d.OpenLow, OpenHigh: d.OpenHigh}
	if d.Low != nil {
		out.Low = valuecodec.DateToProto(*d.Low)
	}
	if d.High != nil {
		out.High = valuecodec.DateToProto(*d.High)
	}
	return out
}

var eventDatingRoles = map[conclusionsummaries.DatingRole]engine.EventDatingRole{
	conclusionsummaries.DatingRoleOccurrence: engine.EventDatingRole_EVENT_DATING_ROLE_OCCURRENCE,
	conclusionsummaries.DatingRoleStart:      engine.EventDatingRole_EVENT_DATING_ROLE_START,
	conclusionsummaries.DatingRoleEnd:        engine.EventDatingRole_EVENT_DATING_ROLE_END,
	conclusionsummaries.DatingRoleAsOf:       engine.EventDatingRole_EVENT_DATING_ROLE_AS_OF,
}

// eventDatingPropertiesProto maps the Properties behind an event's dating, in
// order.
func eventDatingPropertiesProto(in []conclusionsummaries.DatingProperty) []*engine.EventDatingProperty {
	out := make([]*engine.EventDatingProperty, 0, len(in))
	for _, p := range in {
		out = append(out, &engine.EventDatingProperty{PropertyKey: string(p.Key), Role: eventDatingRoles[p.Role]})
	}
	return out
}

func ListPlaceSummaries(in []byte) ([]byte, error) {
	var req engine.ListPlaceSummariesRequest
	if err := proto.Unmarshal(in, &req); err != nil {
		return nil, unmarshalErr("list_place_summaries", err)
	}
	out := &engine.ListPlaceSummariesResponse{}
	err := withProjectCatalog(req.GetProjectDir(), func(c *database.Catalog) error {
		ids, err := parseIDs(req.GetEntityIds())
		if err != nil {
			return err
		}
		var summaries []conclusionsummaries.PlaceSummary
		if len(ids) > 0 {
			summaries, err = conclusionsummaries.ListPlacesOf(c, ids)
		} else {
			summaries, err = conclusionsummaries.ListPlaces(c)
		}
		if err != nil {
			return err
		}
		paths, err := picturePaths(c, summaries, func(h conclusionsummaries.PlaceSummary) []byte { return h.PictureImageFileID })
		if err != nil {
			return err
		}
		for _, h := range summaries {
			p := placeSummaryProto(h, paths)
			p.ListKey = listKeyProto(h.ListKey)
			out.Summaries = append(out.Summaries, p)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return proto.Marshal(out)
}

// placeSummaryProto maps h to the wire; paths gives its lead picture's objects/…
// path (picturePaths), and a nil map leaves it empty.
func placeSummaryProto(h conclusionsummaries.PlaceSummary, paths map[string]string) *engine.PlaceSummary {
	ph := &engine.PlaceSummary{
		PictureImageRelPath:  paths[string(h.PictureImageFileID)],
		Entity:               canonicalEntityProto(h.Entity),
		Names:                h.Names,
		Kind:                 h.Kind,
		Parents:              h.Parents,
		ParentsAreCandidates: h.ParentsAreCandidates,
		TitleSource:          titleSourceWire[h.TitleSource()],
		UpdatedRevision:      h.Updated.Revision,
		UpdatedAt:            h.Updated.At,
	}
	if h.StartDate != nil {
		ph.StartDate = valuecodec.DateToProto(*h.StartDate)
	}
	if h.EndDate != nil {
		ph.EndDate = valuecodec.DateToProto(*h.EndDate)
	}
	for _, r := range h.PartOf {
		ph.PartOf = append(ph.PartOf, placeRelationshipProto(r))
	}
	for _, r := range h.Contains {
		ph.Contains = append(ph.Contains, placeRelationshipProto(r))
	}
	for _, r := range h.Predecessors {
		ph.Predecessors = append(ph.Predecessors, placeRelationshipProto(r))
	}
	for _, r := range h.Successors {
		ph.Successors = append(ph.Successors, placeRelationshipProto(r))
	}
	return ph
}

// organizationSummaryProto maps h to the wire.
func organizationSummaryProto(h conclusionsummaries.OrganizationSummary) *engine.OrganizationSummary {
	return &engine.OrganizationSummary{
		Entity:          canonicalEntityProto(h.Entity),
		Names:           h.Names,
		Type:            termFactsProto(h.Type),
		UpdatedRevision: h.Updated.Revision,
		UpdatedAt:       h.Updated.At,
		TitleSource:     titleSourceWire[h.TitleSource()],
	}
}

func placeRelationshipProto(r conclusionsummaries.PlaceRelationship) *engine.PlaceRelationship {
	out := &engine.PlaceRelationship{
		Entity: canonicalEntityProto(r.Entity),
		Title:  r.Title,
		Kind:   r.Kind,
	}
	if r.StartDate != nil {
		out.StartDate = valuecodec.DateToProto(*r.StartDate)
	}
	if r.EndDate != nil {
		out.EndDate = valuecodec.DateToProto(*r.EndDate)
	}
	return out
}
