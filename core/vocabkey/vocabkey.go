// Package vocabkey holds the product vocabulary keys code reads by name:
// vocabulary origins, the primary Subject kinds, the seeded Property keys on
// them, the seeded term keys it reads, and the derived Property keys matching
// builds. Pure: the seed and the queries live under core/database.
//
// A kind is the key of a primary Subject type. IsPrimaryKind takes a key
// alone; IsPrimaryType takes a catalog type's key and origin.
package vocabkey

import (
	"slices"
	"strings"
)

// Vocabulary origins. A plugin origin is "plugin:<id>"; see IsPluginOrigin.
const (
	OriginProvenencia  = "provenencia"
	OriginUser         = "user"
	originPluginPrefix = "plugin:"
)

// Level is a layer a citation reads: the Source (the record), one of its
// Artifacts (the copy used), one of its Evidence graphs (the item cited), or
// the Citation itself. From S15-62 a format names fields with no level; the
// level stays for owners, built-ins and the order. All four hold metadata
// values, the Citation nearest.
type Level string

const (
	LevelSource   Level = "source"
	LevelArtifact Level = "artifact"
	LevelGraph    Level = "graph"
	LevelCitation Level = "citation"
)

// Levels returns every level, a new slice in order on each call.
func Levels() []Level {
	return []Level{LevelSource, LevelArtifact, LevelGraph, LevelCitation}
}

// NearestFirst returns the levels in the order a format reads a field: the
// Citation, then the Evidence graph, then the Artifact, then the Source. It is
// Levels reversed, a new slice on each call.
func NearestFirst() []Level {
	l := Levels()
	slices.Reverse(l)
	return l
}

// Valid reports whether l is one of Levels. The match is exact.
func (l Level) Valid() bool { return slices.Contains(Levels(), l) }

// SubjectType is a Subject type key, typed for registry maps.
type SubjectType string

// PropertyKey is a Property key, typed for registry maps.
type PropertyKey string

// CompareByOrder ranks two Property keys against a kind's binding order: a key
// in order before one that is not, bound keys by their index in order, the rest
// by key. It is the one ranking for the conclusion page and the evidence
// sheet.
func CompareByOrder(order []PropertyKey, a, b PropertyKey) int {
	ia, ib := slices.Index(order, a), slices.Index(order, b)
	switch {
	case ia >= 0 && ib >= 0:
		if ia != ib {
			return ia - ib
		}
	case ia >= 0:
		return -1
	case ib >= 0:
		return 1
	}
	return strings.Compare(string(a), string(b))
}

// Primary Subject kinds.
const (
	Person = "person"
	Event  = "event"
	Place  = "place"

	Organization = "organization"
)

// FieldPage is the seeded metadata field that holds a Citation's printed page.
// Its own value on the Citation is the page a citation prints (the rule "The
// printed page is a metadata field"); no level above it is read.
const FieldPage = "page"

// Seeded Property keys that matching and search read by name.
const (
	PropertyName         = "name"
	PropertySexAtBirth   = "sex_at_birth"
	PropertyGender       = "gender"
	PropertyEventType    = "event_type"
	PropertyEventName    = "event_name"
	PropertyDate         = "date"
	PropertyStartDate    = "start_date"
	PropertyEndDate      = "end_date"
	PropertyAsOf         = "as_of"
	PropertyToponym      = "toponym"
	PropertyLikeness     = "likeness"
	PropertyEventPicture = "event_picture"
	PropertyPlacePicture = "place_picture"

	PropertyOrganizationName = "organization_name"
	PropertyOrganizationType = "organization_type"

	PropertyPerson       = "person"
	PropertyEvent        = "event"
	PropertyPlace        = "place"
	PropertyRelatedTo    = "related_to"
	PropertyOrganization = "organization"
	PropertyFrom         = "from"
	PropertyTo           = "to"
)

// Bridge types: the seeded Subject types that join two primary Subjects.
const (
	BridgeParticipation     = "participation"
	BridgeRelationship      = "relationship"
	BridgeLocation          = "location"
	BridgePlaceRelationship = "place_relationship"

	BridgeOrganizationMembership    = "organization_membership"
	BridgeOrganizationParticipation = "organization_participation"
)

// EventType is an event_type term key, typed for registry rules.
type EventType string

// Role is a participation role term key, typed for registry rules.
type Role string

// OrganizationType is an organization_type term key, typed for registry rules.
type OrganizationType string

// Seeded term keys matching reads by name.
const (
	EventBirth     EventType = "birth"
	EventDeath     EventType = "death"
	EventBurial    EventType = "burial"
	EventMarriage  EventType = "marriage"
	EventFuneral   EventType = "funeral"
	RoleSubject    Role      = "subject"
	RoleFather     Role      = "father"
	RoleMother     Role      = "mother"
	RoleChild      Role      = "child"
	RoleWitness    Role      = "witness"
	RoleInformant  Role      = "informant"
	RolePallbearer Role      = "pallbearer"

	OrganizationHousehold OrganizationType = "household"

	SexMale     = "male"   // sex_at_birth
	SexFemale   = "female" // sex_at_birth
	GenderMan   = "man"    // gender
	GenderWoman = "woman"  // gender
)

// BridgeTerm is a bridge's disambiguation term key: a participation role, a
// relationship type or a place relationship type, typed for registry rules.
type BridgeTerm string

const (
	// TermPartOf is the place relationship type of a place within a larger one.
	TermPartOf BridgeTerm = "part_of"
	// TermSucceededBy is the place relationship type of a place that came
	// after another.
	TermSucceededBy BridgeTerm = "succeeded_by"

	// Relationship types of a person to related_to.
	TermSpouse      BridgeTerm = "spouse"
	TermParent      BridgeTerm = "parent"
	TermGrandparent BridgeTerm = "grandparent"
	TermSibling     BridgeTerm = "sibling"

	// TermMember is the membership role of a person who belonged to an
	// organization with no further role.
	TermMember BridgeTerm = "member"
)

// BridgeKey is one bridge read from one end: its bridge type, its term in
// canonical direction, the endpoint Property of the end it is read from (empty
// for a symmetric link between two Subjects of one type), and the type of the
// event on a participation.
type BridgeKey struct {
	Type      SubjectType
	Term      BridgeTerm
	End       PropertyKey
	EventType EventType
}

// String joins the non-empty fields with a middle dot, in field order.
func (k BridgeKey) String() string {
	parts := make([]string, 0, 4)
	for _, f := range []string{string(k.Type), string(k.Term), string(k.End), string(k.EventType)} {
		if f != "" {
			parts = append(parts, f)
		}
	}
	return strings.Join(parts, "·")
}

// Derived Property keys the profile builder adds (never seeded).
const (
	PropertyLifespan     = "lifespan"
	PropertyLifespanSpan = "lifespan_span"
)

// GalleryKeys returns the depiction Property keys admitted to a handle's
// gallery, in registry order: Person likeness, then Event and Place pictures.
func GalleryKeys() []string {
	return []string{PropertyLikeness, PropertyEventPicture, PropertyPlacePicture}
}

// kindFact is what code reads about one primary kind: the Property whose
// displayed value titles its handle.
type kindFact struct {
	kind          string
	titleProperty PropertyKey
}

// kindFacts is the declared list of primary kinds, in order. A new kind adds a
// row here.
var kindFacts = []kindFact{
	{Person, PropertyName},
	{Event, PropertyEventName},
	{Place, PropertyToponym},
	{Organization, PropertyOrganizationName},
}

// DatingKeys are the Properties that date a kind of handle: the one-day date
// of an occurrence, the start and end of a span, and the as-of days a record
// shows it under way or in existence. A key a kind leaves empty is not read.
type DatingKeys struct{ Occurrence, Start, End, AsOf PropertyKey }

// datingFact is one row of the dating table: a kind and the Properties that
// date it. The kind is a string because the table holds bridge types as well
// as primary kinds.
type datingFact struct {
	kind string
	keys DatingKeys
}

// datingFacts is the declared table of what dates each kind, in order. Every
// reader of a dating (the pages, the Timeline, the lists, chains at a date)
// reads its keys here; a new dated kind adds a row and its seed bindings.
var datingFacts = []datingFact{
	{Event, DatingKeys{PropertyDate, PropertyStartDate, PropertyEndDate, PropertyAsOf}},
	{BridgeOrganizationMembership, DatingKeys{PropertyDate, PropertyStartDate, PropertyEndDate, PropertyAsOf}},
	{Place, DatingKeys{"", PropertyStartDate, PropertyEndDate, PropertyAsOf}},
	{BridgePlaceRelationship, DatingKeys{"", PropertyStartDate, PropertyEndDate, ""}},
}

// DatingKeysOf returns the Properties that date a handle of the kind, and
// false for a kind that has no dating.
func DatingKeysOf(kind string) (DatingKeys, bool) {
	for _, f := range datingFacts {
		if f.kind == kind {
			return f.keys, true
		}
	}
	return DatingKeys{}, false
}

// MustDatingKeysOf is DatingKeysOf for a package-level reader of a kind it
// names itself: a kind with no row is a programming error and panics.
func MustDatingKeysOf(kind string) DatingKeys {
	keys, ok := DatingKeysOf(kind)
	if !ok {
		panic("vocabkey: no dating keys for kind " + kind)
	}
	return keys
}

// All returns the keys the kind sets, in the table's order (occurrence, start,
// end, as-of), leaving out each it leaves empty.
func (k DatingKeys) All() []PropertyKey {
	var out []PropertyKey
	for _, key := range []PropertyKey{k.Occurrence, k.Start, k.End, k.AsOf} {
		if key != "" {
			out = append(out, key)
		}
	}
	return out
}

// DatingKinds returns the kinds that have a dating, sorted, a new slice on
// each call.
func DatingKinds() []string {
	kinds := make([]string, len(datingFacts))
	for i, f := range datingFacts {
		kinds[i] = f.kind
	}
	slices.Sort(kinds)
	return kinds
}

// PrimaryKinds returns a new slice of the primary kinds on each call.
func PrimaryKinds() []string {
	kinds := make([]string, len(kindFacts))
	for i, f := range kindFacts {
		kinds[i] = f.kind
	}
	return kinds
}

// TitleProperty returns the Property whose displayed value titles a handle of
// the kind, and false for a key that is not a primary kind.
func TitleProperty(kind string) (PropertyKey, bool) {
	for _, f := range kindFacts {
		if f.kind == kind {
			return f.titleProperty, true
		}
	}
	return "", false
}

// IsTitleProperty reports whether key is the title Property of a primary kind.
func IsTitleProperty(key string) bool {
	for _, f := range kindFacts {
		if string(f.titleProperty) == key {
			return true
		}
	}
	return false
}

// IsPrimaryKind reports whether kind is a primary kind. Use it for keys whose
// origin is already known to be provenencia.
func IsPrimaryKind(kind string) bool {
	_, ok := TitleProperty(kind)
	return ok
}

// IsPrimaryType reports whether a catalog type row is a primary kind.
func IsPrimaryType(typeKey, origin string) bool {
	return origin == OriginProvenencia && IsPrimaryKind(typeKey)
}

// IsPluginOrigin reports whether origin is "plugin:<id>" with a non-empty id.
func IsPluginOrigin(origin string) bool {
	return strings.HasPrefix(origin, originPluginPrefix) && len(origin) > len(originPluginPrefix)
}

// Editable reports whether a vocabulary row of this origin may be edited or
// deleted: user and provenencia rows are, a plugin's are not.
func Editable(origin string) bool {
	return origin == OriginUser || origin == OriginProvenencia
}

// ValidOrigin reports whether origin is provenencia, user, or a plugin origin.
func ValidOrigin(origin string) bool {
	return origin == OriginProvenencia || origin == OriginUser || IsPluginOrigin(origin)
}
