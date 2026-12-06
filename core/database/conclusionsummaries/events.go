package conclusionsummaries

import (
	"strings"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/eventtitle"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecodec"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// Term is a term value of a summary: the displayed (kept rank-1) term of a
// Property. Key names a product term only when Origin is the product's.
type Term struct {
	ID     []byte
	Key    string
	Origin string // the term's origin; Key is a product type's only when it is the product's
	Label  string
}

// ProductKey is the key of t when t is the product's own term, else "": a key
// means the product's only within the product's origin. A nil Term has none.
func (t *Term) ProductKey() string {
	if t == nil || t.Origin != vocabkey.OriginProvenencia {
		return ""
	}
	return t.Key
}

// EventSummary is one Event as a row. Its date is its Dating and the
// Properties behind it (DatingProperties). Subjects are the subject-role
// persons, participation ref then person ref. Places are every location's
// kept names with hierarchical parents at the date Dating.Low gives, else Dating.High.
type EventSummary struct {
	Entity         canonicalentities.Entity
	EventName      string
	EventNameCount int
	// Type is the event_type term, with how many values are displayed.
	Type TermFacts
	// Dating is when the event was under way: the one reading of its date,
	// start, end and as-of dates (valuecompare.DatingOf). Order, the Timeline
	// and every date line read it.
	Dating valuecompare.Dating
	// DatingProperties are the Properties whose values stand behind Dating, in
	// the order a reader shows them (event period registry). The slice is
	// shared: read only.
	DatingProperties []DatingProperty
	Subjects         []EventSubject
	// Participants are every person on the event through any role, by id and
	// roles, in the order their participations are linked. The roles are not
	// finished: a reader that shows them labels them (TermLabeler).
	Participants []EventParticipant
	// Organizations are the organizations that take part in the event, in the
	// order their participations are linked.
	Organizations []EventOrganization
	Places        []ChainedPlace
	// PictureImageFileID is the image of the picture the Event leads with;
	// nil when none. Preferred when set and in the gallery, else earliest.
	PictureImageFileID []byte
	// Title is the naming-matrix rule and parts, chosen from the above.
	Title eventtitle.Plan
	// Updated is the handle's latest canonical_entity revision and its time.
	// Filled by List only; zero means none.
	Updated effects.Activity
	// ListKey is the key the row's list sorts by. The list reads fill it onto
	// the rows they return, after composing; the finished rows never hold it.
	ListKey ListKey
}

// DatingRole is the part a Property plays in an event's dating.
type DatingRole int

const (
	DatingRoleOccurrence DatingRole = iota + 1
	DatingRoleStart
	DatingRoleEnd
	DatingRoleAsOf
)

// DatingProperty is one Property behind an event's dating, with its role.
type DatingProperty struct {
	Key  vocabkey.PropertyKey
	Role DatingRole
}

// EventSubject is one person on an event through a subject-role participation.
type EventSubject struct {
	Entity         canonicalentities.Entity
	Name           *namevalue.Value
	NameValueCount int
}

// EventOrganization is one organization on an event through its organization
// participation: its kept organization_name values in rank order.
type EventOrganization struct {
	Entity canonicalentities.Entity
	Names  []string
}

// titleText is the organization's part of an event title: its first kept
// name, else its research label, else "".
func (o EventOrganization) titleText() string {
	return titleText(o.Names, o.Entity.Label)
}

// titleText is the first kept name, else the research label, else "": what an
// organization or a place reads as inside a composed title.
func titleText(names []string, label string) string {
	for _, n := range names {
		if n = strings.TrimSpace(n); n != "" {
			return n
		}
	}
	return conclusiontitle.Label(label)
}

// EventParticipant is one entity on an event through its participations and the
// distinct roles those carry, in link order.
type EventParticipant struct {
	ID    []byte
	Roles []Term
}

// rolesByNeighbor is the one collapse rule for an event's participants: links
// in input order; neighbors are de-duplicated in first-seen order; each link
// adds its role term to its neighbor's roles unless that term is already
// there. A link with no term, or whose term label does not know, adds no role.
// The ids are copies, so the result does not alias the links.
func rolesByNeighbor(links []graphcache.Link, label func(id []byte, key string) (Term, bool)) []EventParticipant {
	var out []EventParticipant
	index := map[string]int{}
	seen := map[string]map[string]struct{}{}
	for _, l := range links {
		i, ok := index[string(l.Neighbor)]
		if !ok {
			i = len(out)
			index[string(l.Neighbor)] = i
			out = append(out, EventParticipant{ID: append([]byte(nil), l.Neighbor...)})
		}
		if len(l.TermID) == 0 {
			continue
		}
		if _, have := seen[string(l.Neighbor)][string(l.TermID)]; have {
			continue
		}
		if t, ok := label(l.TermID, l.TermKey); ok {
			if seen[string(l.Neighbor)] == nil {
				seen[string(l.Neighbor)] = map[string]struct{}{}
			}
			seen[string(l.Neighbor)][string(l.TermID)] = struct{}{}
			out[i].Roles = append(out[i].Roles, t)
		}
	}
	return out
}

// eventTitle chooses the summary's title from its own parts: subjects in
// summary order, the organizations in link order, and the first place with a
// name or a label.
func eventTitle(h EventSummary) eventtitle.Plan {
	parts := eventtitle.Parts{
		RecordedName:  h.EventName,
		ResearchLabel: h.Entity.Label,
		Ref:           h.Entity.Ref,
		Place:         firstPlaceTitle(h.Places),
	}
	for _, o := range h.Organizations {
		if text := o.titleText(); text != "" {
			parts.Organizations = append(parts.Organizations, text)
		}
	}
	if t := h.Type.Term; t != nil {
		parts.TypeKey, parts.TypeOrigin, parts.TypeLabel = t.Key, t.Origin, t.Label
	}
	for _, s := range h.Subjects {
		parts.Subjects = append(parts.Subjects, eventtitle.Subject{Name: s.Name})
	}
	return eventtitle.Choose(parts)
}

// firstPlaceTitle is the first Place that has a title text: its first kept
// name, else its research label. A place with neither is skipped.
func firstPlaceTitle(places []ChainedPlace) string {
	for _, p := range places {
		if text := titleText(p.Names, p.Entity.Label); text != "" {
			return text
		}
	}
	return ""
}

func unmarshalDate(b []byte) (*datevalue.Value, error) {
	if len(b) == 0 {
		return nil, nil
	}
	v, err := valuecodec.UnmarshalDate(b)
	if err != nil {
		return nil, err
	}
	return &v, nil
}

// PrimaryKind is vocabkey.Event.
func (t EventSummary) PrimaryKind() string { return vocabkey.Event }

// LeadPicture is the image File of the picture the Event leads with.
func (t EventSummary) LeadPicture() []byte { return t.PictureImageFileID }

// EntityID is the raw id of the entity the row summarizes.
func (t EventSummary) EntityID() []byte { return t.Entity.ID }

// TitleSource is the title source of the naming-matrix rule that titles the Event.
func (t EventSummary) TitleSource() conclusiontitle.Source { return t.Title.Rule.TitleSource() }

// RowListKey is the row's ListKey.
func (t EventSummary) RowListKey() ListKey { return t.ListKey }

// withList returns the row with its list-only fields set.
func (t EventSummary) withList(key ListKey, updated effects.Activity) EventSummary {
	t.ListKey, t.Updated = key, updated
	return t
}

func (t EventSummary) isRow() {}
