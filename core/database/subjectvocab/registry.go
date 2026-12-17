package subjectvocab

import (
	"github.com/Jake-Robins-Studios/provenencia/core/connectrules"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
)

// Declarative provenencia Interpretation subject vocabulary (create-time starter).
// Presentation and non-bridge locked bindings live here. The connect matrix
// (bridge endpoints + disambiguation) lives in core/connectrules; Install
// derives bridge bindings from connectrules.BridgeBindings().
// Term capabilities (birthday facets, tree-edge roles, …) are deferred until a later PR.

const (
	RoleRoot        = "root"
	RoleBridge      = "bridge"
	RoleReification = "reification"

	DisambiguationNone                  = connectrules.DisambiguationNone
	DisambiguationRole                  = connectrules.DisambiguationRole
	DisambiguationRelationshipType      = connectrules.DisambiguationRelationshipType
	DisambiguationPlaceRelationshipType = connectrules.DisambiguationPlaceRelationshipType
)

type presentation struct {
	L10nKey    string
	IconSymbol string
}

type seedType struct {
	Key, Label, Description, RefPrefix, CandidateRefPrefix string
	Role                                                   string
	Placeable                                              bool
	PaletteSort                                            int
	RequiresCitationAtCreate                               bool
	Presentation                                           presentation
}

type seedProperty struct {
	Key, Label, Description, ValueType, Cardinality string
}

type seedBinding struct {
	TypeKey, PropertyKey string
	SortOrder            int
	Locked               bool
}

type seedTerm struct {
	PropertyKey, Key, Label, Description string
	Directed                             bool
	// Inverse is the term that reads this relationship from the other end.
	Inverse string
	// Neutral terms are no evidence either way (an "unknown" sex at birth).
	Neutral bool
}

var seedTypes = []seedType{
	{
		Key: "person", Label: "Person",
		Description: "A person represented by interpreted evidence.",
		RefPrefix:   "PER", CandidateRefPrefix: "CPR",
		Role: RoleRoot, Placeable: true, PaletteSort: 0,
		Presentation: presentation{
			L10nKey: "subjectType.person", IconSymbol: "subject_person",
		},
	},
	{
		Key: "event", Label: "Event",
		Description: "An occurrence represented by interpreted evidence.",
		RefPrefix:   "EVT", CandidateRefPrefix: "CEV",
		Role: RoleRoot, Placeable: true, PaletteSort: 1,
		Presentation: presentation{
			L10nKey: "subjectType.event", IconSymbol: "subject_event",
		},
	},
	{
		Key: "place", Label: "Place",
		Description: "A geographic feature at one grain (town, township, colony, farm, …).",
		RefPrefix:   "PLC", CandidateRefPrefix: "CPL",
		Role: RoleRoot, Placeable: true, PaletteSort: 2,
		Presentation: presentation{
			L10nKey: "subjectType.place", IconSymbol: "subject_place",
		},
	},
	{
		Key: "organization", Label: "Organization",
		Description: "A body people belonged to: a household, a regiment, an employer, a congregation, a club or a school.",
		RefPrefix:   "ORG", CandidateRefPrefix: "COR",
		Role: RoleRoot, Placeable: true, PaletteSort: 3,
		Presentation: presentation{
			L10nKey: "subjectType.organization", IconSymbol: "subject_organization",
		},
	},
	{
		Key: "relationship", Label: "Relationship",
		Description: "A general association when evidence is not a more specific event/context structure.",
		RefPrefix:   "REL", CandidateRefPrefix: "CRL",
		Role: RoleBridge, RequiresCitationAtCreate: true, PaletteSort: 4,
		Presentation: presentation{
			L10nKey: "subjectType.relationship", IconSymbol: "subject_relationship",
		},
	},
	{
		Key: "participation", Label: "Participation",
		Description: "Association between a person and an event, including role.",
		RefPrefix:   "PTN", CandidateRefPrefix: "CPA",
		Role: RoleBridge, RequiresCitationAtCreate: true, PaletteSort: 5,
		Presentation: presentation{
			L10nKey: "subjectType.participation", IconSymbol: "subject_participation",
		},
	},
	{
		Key: "location", Label: "Location",
		Description: "Association between an event and a place.",
		RefPrefix:   "LOC", CandidateRefPrefix: "CLO",
		Role: RoleBridge, RequiresCitationAtCreate: true, PaletteSort: 6,
		Presentation: presentation{
			L10nKey: "subjectType.location", IconSymbol: "subject_location",
		},
	},
	{
		Key: "place_relationship", Label: "Place relationship",
		Description: "Association between two places: part-of or succession.",
		RefPrefix:   "PLR", CandidateRefPrefix: "CLR",
		Role: RoleBridge, RequiresCitationAtCreate: true, PaletteSort: 7,
		Presentation: presentation{
			L10nKey: "subjectType.place_relationship", IconSymbol: "subject_place_relationship",
		},
	},
	{
		Key: "organization_membership", Label: "Membership",
		Description: "Association between a person and an organization they belonged to, with a role and dates.",
		RefPrefix:   "MBR", CandidateRefPrefix: "CMB",
		Role: RoleBridge, RequiresCitationAtCreate: true, PaletteSort: 8,
		Presentation: presentation{
			L10nKey: "subjectType.organization_membership", IconSymbol: "subject_organization_membership",
		},
	},
	{
		Key: "organization_participation", Label: "Organization participation",
		Description: "Association between an organization and an event it took part in.",
		RefPrefix:   "OPT", CandidateRefPrefix: "COP",
		Role: RoleBridge, RequiresCitationAtCreate: true, PaletteSort: 9,
		Presentation: presentation{
			L10nKey: "subjectType.organization_participation", IconSymbol: "subject_organization_participation",
		},
	},
	{
		Key: "source", Label: "Source",
		Description: "A Source reified so other evidence can refer to or comment on it.",
		RefPrefix:   "SRN", CandidateRefPrefix: "CSR",
		Role: RoleReification, PaletteSort: 10,
		Presentation: presentation{
			L10nKey: "subjectType.source", IconSymbol: "subject_source",
		},
	},
}

var seedProperties = []seedProperty{
	{Key: "name", Label: "Name", ValueType: propertymeta.ValueTypeName},
	{Key: "sex_at_birth", Label: "Sex at birth", Description: "Sex recorded or assigned at birth. Product term vocabulary.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "gender", Label: "Gender", Description: "Gender identity. Separate from sex recorded or assigned at birth. Product term vocabulary.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "event_type", Label: "Event type", Description: "Kind of event (birth, residence, …). Product term vocabulary.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "event_name", Label: "Event name", Description: "Recorded name of a historical event. Not a personal NameValue.", ValueType: propertymeta.ValueTypeText},
	{Key: "date", Label: "Date", Description: "Point-in-time when the event occurred. Prefer this for births, deaths, and other one-day facts. Use Start date and End date when the event lasts across a range, and As of for a day a record shows it under way.", ValueType: propertymeta.ValueTypeDate},
	{Key: "start_date", Label: "Start date", Description: "When an event, membership or place began (a residence, a voyage, a town's founding). Leave empty for one-day events that only need Date.", ValueType: propertymeta.ValueTypeDate},
	{Key: "end_date", Label: "End date", Description: "When an event, membership or place ended. Pair with Start date. A day it was last known under way or in existence is As of.", ValueType: propertymeta.ValueTypeDate},
	{Key: "as_of", Label: "As of", Description: "A day a record shows the event or membership under way, or the place in existence, from a record made then (an obituary's \"of Town Y\", a directory's year). Not when it began, ended or happened. More than one is allowed.", ValueType: propertymeta.ValueTypeDate, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "role", Label: "Role", Description: "Participation role (subject, father, …). Product term vocabulary.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "relationship_type", Label: "Relationship type", Description: "Directed kinship: person is this type of related_to. Spouse, sibling, and cousin are symmetric.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "place_relationship_type", Label: "Place relationship type", Description: "Part of or succeeded by. Product-locked vocabulary.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "from", Label: "From", Description: "Place relationship: the part, or the predecessor", ValueType: propertymeta.ValueTypeSubject},
	{Key: "to", Label: "To", Description: "Place relationship: the whole, or the successor", ValueType: propertymeta.ValueTypeSubject},
	{Key: "person", Label: "Person", Description: "Target hint: person (on a relationship: who is the typed relative)", ValueType: propertymeta.ValueTypeSubject},
	{Key: "event", Label: "Event", Description: "Target hint: event", ValueType: propertymeta.ValueTypeSubject},
	{Key: "place", Label: "Place", Description: "Target hint: place", ValueType: propertymeta.ValueTypeSubject},
	{Key: "organization_name", Label: "Organization name", Description: "Name of an organization as a record gives it. Not a personal NameValue. More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "organization_type", Label: "Organization type", Description: "Kind of organization (household, military, and so on). Product term vocabulary; add your own terms.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "membership_role", Label: "Membership role", Description: "The person's role in the organization (member, or one you add). Product term vocabulary; add your own terms.", ValueType: propertymeta.ValueTypeTerm},
	{Key: "organization", Label: "Organization", Description: "Target hint: organization", ValueType: propertymeta.ValueTypeSubject},
	{Key: "related_to", Label: "Related to", Description: "Target hint: person (on a relationship: the other end — person is the X of related_to)", ValueType: propertymeta.ValueTypeSubject},
	{Key: "mentions", Label: "Mentions", Description: "Target hint: source", ValueType: propertymeta.ValueTypeSubject},
	{Key: "remark", Label: "Remark", Description: "Free-text commentary about a source subject", ValueType: propertymeta.ValueTypeText},
	{Key: "toponym", Label: "Toponym", Description: "Place name as interpreted from a Source", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "interests", Label: "Interests", Description: "Free-text interests. More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "likeness", Label: "Likeness", Description: "A picture of this person: a region of a cited page and the image of it. More than one is allowed.", ValueType: propertymeta.ValueTypeDepiction, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "event_picture", Label: "Picture", Description: "A picture of this event: a region of a cited page and the image of it. More than one is allowed.", ValueType: propertymeta.ValueTypeDepiction, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "place_picture", Label: "Picture", Description: "A picture of this place: a region of a cited page and the image of it. More than one is allowed.", ValueType: propertymeta.ValueTypeDepiction, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "religion", Label: "Religion", Description: "Religion or denomination as recorded. More than one value is allowed. Product term vocabulary; add your own terms.", ValueType: propertymeta.ValueTypeTerm, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "languages_spoken", Label: "Languages spoken", Description: "Languages the person spoke. More than one value is allowed. Product term vocabulary; add your own terms.", ValueType: propertymeta.ValueTypeTerm, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "height", Label: "Height", Description: "Height as recorded, with its unit (5 ft 9 in, 175 cm). More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "weight", Label: "Weight", Description: "Weight as recorded, with its unit (160 lb, 72 kg). More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "eye_color", Label: "Eye color", Description: "Eye color as recorded. More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "hair_color", Label: "Hair color", Description: "Hair color as recorded. More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "complexion", Label: "Complexion", Description: "Complexion as recorded. More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
	{Key: "occupation", Label: "Occupation", Description: "Trade or skill set, as a record's occupation column gives it (carpenter, software developer). A job held for a span is a membership in the employer, not an occupation. More than one value is allowed.", ValueType: propertymeta.ValueTypeText, Cardinality: propertymeta.CardinalityMultiple},
}

// Non-bridge bindings from docs/seeded-vocabulary.md §3.3.
// Locked = the Properties page must not unbind it: Conclusion ordering
// (event dates), or a slot the screens key into (event_type, name, toponym).
// Bridge type bindings come from connectrules.BridgeBindings() at Install time.
var seedBindings = []seedBinding{
	{TypeKey: "person", PropertyKey: "name", SortOrder: 0, Locked: true},
	{TypeKey: "person", PropertyKey: "likeness", SortOrder: 1, Locked: true},
	{TypeKey: "person", PropertyKey: "sex_at_birth", SortOrder: 2},
	{TypeKey: "person", PropertyKey: "gender", SortOrder: 3},
	{TypeKey: "person", PropertyKey: "interests", SortOrder: 4},
	{TypeKey: "person", PropertyKey: "religion", SortOrder: 5},
	{TypeKey: "person", PropertyKey: "languages_spoken", SortOrder: 6},
	{TypeKey: "person", PropertyKey: "height", SortOrder: 7},
	{TypeKey: "person", PropertyKey: "weight", SortOrder: 8},
	{TypeKey: "person", PropertyKey: "eye_color", SortOrder: 9},
	{TypeKey: "person", PropertyKey: "hair_color", SortOrder: 10},
	{TypeKey: "person", PropertyKey: "complexion", SortOrder: 11},
	{TypeKey: "person", PropertyKey: "occupation", SortOrder: 12},

	{TypeKey: "event", PropertyKey: "event_type", SortOrder: 0, Locked: true},
	{TypeKey: "event", PropertyKey: "event_name", SortOrder: 1},
	{TypeKey: "event", PropertyKey: "date", SortOrder: 2, Locked: true},
	{TypeKey: "event", PropertyKey: "start_date", SortOrder: 3, Locked: true},
	{TypeKey: "event", PropertyKey: "end_date", SortOrder: 4, Locked: true},
	{TypeKey: "event", PropertyKey: "as_of", SortOrder: 5, Locked: true},
	{TypeKey: "event", PropertyKey: "event_picture", SortOrder: 6, Locked: true},

	{TypeKey: "place", PropertyKey: "toponym", SortOrder: 0, Locked: true},
	{TypeKey: "place", PropertyKey: "start_date", SortOrder: 1, Locked: true},
	{TypeKey: "place", PropertyKey: "end_date", SortOrder: 2, Locked: true},
	{TypeKey: "place", PropertyKey: "as_of", SortOrder: 3, Locked: true},
	{TypeKey: "place", PropertyKey: "place_picture", SortOrder: 4, Locked: true},

	// Bridge endpoints + type come from connectrules; membership span is here.
	{TypeKey: "place_relationship", PropertyKey: "start_date", SortOrder: 3, Locked: true},
	{TypeKey: "place_relationship", PropertyKey: "end_date", SortOrder: 4, Locked: true},

	{TypeKey: "organization", PropertyKey: "organization_name", SortOrder: 0, Locked: true},
	{TypeKey: "organization", PropertyKey: "organization_type", SortOrder: 1, Locked: true},

	{TypeKey: "organization_membership", PropertyKey: "date", SortOrder: 3, Locked: true},
	{TypeKey: "organization_membership", PropertyKey: "start_date", SortOrder: 4, Locked: true},
	{TypeKey: "organization_membership", PropertyKey: "end_date", SortOrder: 5, Locked: true},
	{TypeKey: "organization_membership", PropertyKey: "as_of", SortOrder: 6, Locked: true},

	{TypeKey: "source", PropertyKey: "mentions", SortOrder: 0},
	{TypeKey: "source", PropertyKey: "remark", SortOrder: 1},
}

// Property terms from docs/seeded-vocabulary.md §3.4–3.11.
var seedTerms = []seedTerm{
	{PropertyKey: "sex_at_birth", Key: "female", Label: "Female"},
	{PropertyKey: "sex_at_birth", Key: "male", Label: "Male"},
	{PropertyKey: "sex_at_birth", Key: "intersex", Label: "Intersex"},
	{PropertyKey: "sex_at_birth", Key: "indeterminate", Label: "Indeterminate", Neutral: true},
	{PropertyKey: "sex_at_birth", Key: "unknown", Label: "Unknown", Neutral: true},

	{PropertyKey: "gender", Key: "man", Label: "Man"},
	{PropertyKey: "gender", Key: "woman", Label: "Woman"},
	{PropertyKey: "gender", Key: "non_binary", Label: "Non-binary"},

	{PropertyKey: "event_type", Key: "birth", Label: "Birth"},
	{PropertyKey: "event_type", Key: "death", Label: "Death"},
	{PropertyKey: "event_type", Key: "marriage", Label: "Marriage"},
	{PropertyKey: "event_type", Key: "engagement", Label: "Engagement"},
	{PropertyKey: "event_type", Key: "baptism", Label: "Baptism"},
	{PropertyKey: "event_type", Key: "burial", Label: "Burial"},
	{PropertyKey: "event_type", Key: "funeral", Label: "Funeral"},
	{PropertyKey: "event_type", Key: "residence", Label: "Residence"},
	{PropertyKey: "event_type", Key: "migration", Label: "Migration"},
	{PropertyKey: "event_type", Key: "travel", Label: "Travel"},

	{PropertyKey: "role", Key: "subject", Label: "Subject"},
	{PropertyKey: "role", Key: "father", Label: "Father"},
	{PropertyKey: "role", Key: "mother", Label: "Mother"},
	{PropertyKey: "role", Key: "child", Label: "Child"},
	{PropertyKey: "role", Key: "witness", Label: "Witness"},
	{PropertyKey: "role", Key: "informant", Label: "Informant"},
	{PropertyKey: "role", Key: "pallbearer", Label: "Pallbearer"},

	{PropertyKey: "relationship_type", Key: "spouse", Label: "Spouse"},
	{PropertyKey: "relationship_type", Key: "sibling", Label: "Sibling"},
	{PropertyKey: "relationship_type", Key: "cousin", Label: "Cousin"},
	{PropertyKey: "relationship_type", Key: "parent", Label: "Parent", Directed: true, Inverse: "child"},
	{PropertyKey: "relationship_type", Key: "child", Label: "Child", Directed: true, Inverse: "parent"},
	{PropertyKey: "relationship_type", Key: "grandparent", Label: "Grandparent", Directed: true, Inverse: "grandchild"},
	{PropertyKey: "relationship_type", Key: "grandchild", Label: "Grandchild", Directed: true, Inverse: "grandparent"},
	{PropertyKey: "relationship_type", Key: "pibling", Label: "Aunt / uncle", Directed: true, Inverse: "nibling"},
	{PropertyKey: "relationship_type", Key: "nibling", Label: "Niece / nephew", Directed: true, Inverse: "pibling"},
	{PropertyKey: "relationship_type", Key: "guardian", Label: "Guardian", Directed: true, Inverse: "ward"},
	{PropertyKey: "relationship_type", Key: "ward", Label: "Ward", Directed: true, Inverse: "guardian"},

	{PropertyKey: "place_relationship_type", Key: "part_of", Label: "Part of",
		Description: "From is part of to. Builds display chains.", Directed: true},
	{PropertyKey: "place_relationship_type", Key: "succeeded_by", Label: "Succeeded by",
		Description: "From was succeeded by to. Lineage; never a chain.", Directed: true},

	{PropertyKey: "organization_type", Key: "military", Label: "Military"},
	{PropertyKey: "organization_type", Key: "household", Label: "Household"},
	{PropertyKey: "organization_type", Key: "company", Label: "Company"},
	{PropertyKey: "organization_type", Key: "government", Label: "Government"},
	{PropertyKey: "organization_type", Key: "religious", Label: "Religious"},
	{PropertyKey: "organization_type", Key: "club", Label: "Club or society"},
	{PropertyKey: "organization_type", Key: "school", Label: "School"},
	{PropertyKey: "organization_type", Key: "medical", Label: "Medical"},
	{PropertyKey: "organization_type", Key: "charity", Label: "Charity or nonprofit"},

	{PropertyKey: "membership_role", Key: "member", Label: "Member"},

	{PropertyKey: "religion", Key: "catholic", Label: "Catholic"},

	{PropertyKey: "languages_spoken", Key: "english", Label: "English"},
}
