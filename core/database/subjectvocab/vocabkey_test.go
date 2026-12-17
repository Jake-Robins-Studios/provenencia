package subjectvocab

import (
	"slices"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
)

// vocabkey names the seed's primary kinds and the Property keys code reads by
// name; the seed stays the source of truth for what exists.
func TestVocabKeysMatchSeed(t *testing.T) {
	var roots []string
	for _, st := range seedTypes {
		if st.Role == RoleRoot {
			roots = append(roots, st.Key)
		}
	}
	want := vocabkey.PrimaryKinds()
	slices.Sort(roots)
	slices.Sort(want)
	if !slices.Equal(roots, want) {
		t.Errorf("seed root types %v, vocabkey.PrimaryKinds %v", roots, want)
	}

	seeded := map[string]bool{}
	for _, p := range seedProperties {
		seeded[p.Key] = true
	}
	seededTypes := map[string]bool{}
	for _, st := range seedTypes {
		seededTypes[st.Key] = true
	}
	for _, key := range []string{
		vocabkey.BridgeParticipation, vocabkey.BridgeRelationship,
		vocabkey.BridgeLocation, vocabkey.BridgePlaceRelationship,
		vocabkey.BridgeOrganizationMembership, vocabkey.BridgeOrganizationParticipation,
	} {
		if !seededTypes[key] {
			t.Errorf("vocabkey bridge type %q is not a seeded type", key)
		}
	}
	for _, key := range []string{
		vocabkey.PropertyPerson, vocabkey.PropertyEvent, vocabkey.PropertyPlace,
		vocabkey.PropertyRelatedTo, vocabkey.PropertyFrom, vocabkey.PropertyTo,
		vocabkey.PropertyOrganization,
	} {
		if !seeded[key] {
			t.Errorf("vocabkey Property %q is not a seeded Property", key)
		}
	}
	for _, key := range []string{
		vocabkey.PropertyName, vocabkey.PropertySexAtBirth, vocabkey.PropertyGender,
		vocabkey.PropertyEventType, vocabkey.PropertyEventName, vocabkey.PropertyDate, vocabkey.PropertyStartDate,
		vocabkey.PropertyEndDate, vocabkey.PropertyAsOf, vocabkey.PropertyToponym,
		vocabkey.PropertyLikeness, vocabkey.PropertyEventPicture, vocabkey.PropertyPlacePicture,
		vocabkey.PropertyOrganizationName, vocabkey.PropertyOrganizationType,
	} {
		if !seeded[key] {
			t.Errorf("vocabkey Property %q is not a seeded Property", key)
		}
	}
	byKey := map[string]seedProperty{}
	for _, p := range seedProperties {
		byKey[p.Key] = p
	}
	for _, key := range vocabkey.GalleryKeys() {
		p, ok := byKey[key]
		if !ok {
			t.Errorf("GalleryKeys entry %q is not a seeded Property", key)
			continue
		}
		if p.ValueType != propertymeta.ValueTypeDepiction {
			t.Errorf("GalleryKeys entry %q ValueType %q, want depiction", key, p.ValueType)
		}
	}

	terms := map[string]bool{}
	for _, tm := range seedTerms {
		terms[tm.PropertyKey+"/"+tm.Key] = true
	}
	for _, tc := range []struct{ property, key string }{
		{vocabkey.PropertyEventType, string(vocabkey.EventBirth)},
		{vocabkey.PropertyEventType, string(vocabkey.EventDeath)},
		{vocabkey.PropertyEventType, string(vocabkey.EventBurial)},
		{vocabkey.PropertyEventType, string(vocabkey.EventMarriage)},
		{vocabkey.PropertyEventType, string(vocabkey.EventFuneral)},
		{"role", string(vocabkey.RoleSubject)},
		{"role", string(vocabkey.RoleFather)},
		{"role", string(vocabkey.RoleMother)},
		{"role", string(vocabkey.RoleChild)},
		{"role", string(vocabkey.RoleWitness)},
		{"role", string(vocabkey.RoleInformant)},
		{"role", string(vocabkey.RolePallbearer)},
		{vocabkey.PropertyOrganizationType, string(vocabkey.OrganizationHousehold)},
		{"relationship_type", string(vocabkey.TermSpouse)},
		{"relationship_type", string(vocabkey.TermParent)},
		{"relationship_type", string(vocabkey.TermGrandparent)},
		{"relationship_type", string(vocabkey.TermSibling)},
		{"place_relationship_type", string(vocabkey.TermPartOf)},
		{"membership_role", string(vocabkey.TermMember)},
		{vocabkey.PropertySexAtBirth, vocabkey.SexMale},
		{vocabkey.PropertySexAtBirth, vocabkey.SexFemale},
		{vocabkey.PropertyGender, vocabkey.GenderMan},
		{vocabkey.PropertyGender, vocabkey.GenderWoman},
	} {
		if !terms[tc.property+"/"+tc.key] {
			t.Errorf("vocabkey term %q is not a seeded %s term", tc.key, tc.property)
		}
	}
}

// Each kind's title Property is bound to the kind's seeded type.
func TestTitlePropertiesAreBound(t *testing.T) {
	for _, kind := range vocabkey.PrimaryKinds() {
		prop, ok := vocabkey.TitleProperty(kind)
		if !ok {
			t.Errorf("kind %q has no title Property", kind)
			continue
		}
		bound := false
		for _, b := range seedBindings {
			if b.TypeKey == kind && b.PropertyKey == string(prop) {
				bound = true
			}
		}
		if !bound {
			t.Errorf("title Property %q is not a seeded binding of %q", prop, kind)
		}
	}
}

// Every Property that dates a kind is bound to it, so a handle of the kind can
// record each one.
func TestDatingKeysAreBound(t *testing.T) {
	for _, kind := range vocabkey.DatingKinds() {
		keys, _ := vocabkey.DatingKeysOf(kind)
		for _, key := range []vocabkey.PropertyKey{keys.Occurrence, keys.Start, keys.End, keys.AsOf} {
			if key == "" {
				continue
			}
			bound := false
			for _, b := range seedBindings {
				if b.TypeKey == kind && b.PropertyKey == string(key) {
					bound = true
				}
			}
			if !bound {
				t.Errorf("dating Property %q is not a seeded binding of %q", key, kind)
			}
		}
	}
}
