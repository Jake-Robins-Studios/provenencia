package handlers

import (
	"errors"
	"slices"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab"
	"github.com/Jake-Robins-Studios/provenencia/core/goldenfile"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/google/uuid"
	"google.golang.org/protobuf/proto"
)

func TestCreateUpdateDeleteProperty(t *testing.T) {
	runRPC(t, CreateProperty, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "create update delete round trip",
			reqFn: func(t *testing.T) proto.Message {
				dir, userID, _ := sourceFixture(t)
				return &engine.CreatePropertyRequest{
					ProjectDir: dir, UserId: userID, Label: "Custom Fact", ValueType: "text",
				}
			},
			after: func(t *testing.T, out []byte, req proto.Message) {
				var created engine.CreatePropertyResponse
				if err := proto.Unmarshal(out, &created); err != nil {
					t.Fatal(err)
				}
				if created.Property.GetKey() != "custom-fact" || created.Property.GetOrigin() != "user" || created.Property.GetCardinality() != "single" {
					t.Fatalf("%+v", created.Property)
				}
				cr := req.(*engine.CreatePropertyRequest)
				severalOut, err := CreateProperty(marshalProto(t, &engine.CreatePropertyRequest{
					ProjectDir: cr.ProjectDir, UserId: cr.UserId,
					Label: "Languages Spoken", ValueType: "text", Cardinality: "multiple",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var several engine.CreatePropertyResponse
				if err := proto.Unmarshal(severalOut, &several); err != nil {
					t.Fatal(err)
				}
				if several.Property.GetCardinality() != "multiple" {
					t.Fatalf("%+v", several.Property)
				}
				uout, err := UpdateProperty(marshalProto(t, &engine.UpdatePropertyRequest{
					ProjectDir: cr.ProjectDir, UserId: cr.UserId,
					PropertyId: created.Property.GetId(), Label: "Custom Fact 2", ValueType: "text",
				}))
				if err != nil {
					t.Fatal(err)
				}
				var updated engine.UpdatePropertyResponse
				if err := proto.Unmarshal(uout, &updated); err != nil {
					t.Fatal(err)
				}
				if updated.Property.GetLabel() != "Custom Fact 2" || updated.Property.GetCardinality() != "single" {
					t.Fatalf("%+v", updated.Property)
				}
				if _, err := DeleteProperty(marshalProto(t, &engine.DeletePropertyRequest{
					ProjectDir: cr.ProjectDir, UserId: cr.UserId, PropertyId: created.Property.GetId(),
				})); err != nil {
					t.Fatal(err)
				}
			},
		},
	})
}

func TestGetPropertiesWorkspace(t *testing.T) {
	runRPC(t, GetPropertiesWorkspace, []rpcTest{
		{name: "bad proto", raw: []byte{0xff}, wantErr: true},
		{
			name: "loads properties types and groups",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _, _ := subjectFixture(t)
				return &engine.GetPropertiesWorkspaceRequest{ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var got engine.GetPropertiesWorkspaceResponse
				if err := proto.Unmarshal(out, &got); err != nil {
					t.Fatal(err)
				}
				if len(got.Properties) == 0 || len(got.Types) == 0 || len(got.Groups) == 0 {
					t.Fatalf("empty workspace props=%d types=%d groups=%d", len(got.Properties), len(got.Types), len(got.Groups))
				}
				if len(got.Groups) != len(got.Types) {
					t.Fatalf("groups %d types %d", len(got.Groups), len(got.Types))
				}
			},
		},
		{
			name: "lists seeded properties",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _ := sourceFixture(t)
				return &engine.GetPropertiesWorkspaceRequest{ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.GetPropertiesWorkspaceResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				foundName, foundToponym, foundGender, foundInterests, foundLikeness := false, false, false, false, false
				for _, p := range resp.Properties {
					if p.GetKey() == "name" && p.GetValueType() == "name" && p.GetCardinality() == "single" {
						foundName = true
					}
					if p.GetKey() == "toponym" && p.GetCardinality() == "multiple" {
						foundToponym = true
					}
					if p.GetKey() == "gender" && p.GetValueType() == "term" && p.GetCardinality() == "single" {
						foundGender = true
					}
					if p.GetKey() == "interests" && p.GetValueType() == "text" && p.GetCardinality() == "multiple" {
						foundInterests = true
					}
					if p.GetKey() == "likeness" && p.GetValueType() == "depiction" && p.GetCardinality() == "multiple" {
						foundLikeness = true
					}
				}
				if !foundName || !foundToponym || !foundGender || !foundInterests || !foundLikeness {
					t.Fatalf("name=%v toponym=%v gender=%v interests=%v likeness=%v", foundName, foundToponym, foundGender, foundInterests, foundLikeness)
				}
			},
		},
		{
			name: "locked bindings and connect rules",
			reqFn: func(t *testing.T) proto.Message {
				dir, _, _ := sourceFixture(t)
				return &engine.GetPropertiesWorkspaceRequest{ProjectDir: dir}
			},
			after: func(t *testing.T, out []byte, _ proto.Message) {
				var resp engine.GetPropertiesWorkspaceResponse
				if err := proto.Unmarshal(out, &resp); err != nil {
					t.Fatal(err)
				}
				var participationID string
				for _, typ := range resp.Types {
					if typ.GetKey() == "participation" {
						participationID = typ.GetId()
						break
					}
				}
				if participationID == "" {
					t.Fatal("missing participation")
				}
				locked := 0
				for _, g := range resp.Groups {
					if g.GetSubjectTypeId() != participationID {
						continue
					}
					for _, f := range g.Properties {
						if f.GetLocked() {
							locked++
						}
					}
				}
				if locked != 3 {
					t.Fatalf("locked=%d want 3", locked)
				}
				cout, err := ListConnectRules(marshalProto(t, &engine.ListConnectRulesRequest{}))
				if err != nil {
					t.Fatal(err)
				}
				var rules engine.ListConnectRulesResponse
				if err := proto.Unmarshal(cout, &rules); err != nil {
					t.Fatal(err)
				}
				if len(rules.Rules) < 3 {
					t.Fatalf("rules=%d", len(rules.Rules))
				}
				hasEdges := false
				for _, r := range rules.Rules {
					if !r.GetRefuse() && len(r.GetEdges()) == 2 {
						hasEdges = true
						break
					}
				}
				if !hasEdges {
					t.Fatal("connect rules missing edges")
				}
			},
		},
	})
}

func TestReorderSubjectTypeProperties(t *testing.T) {
	dir, userID, _, personID := subjectFixture(t)
	list := func() []string { return bindingIDsForType(t, dir, personID) }
	ids := list()
	if len(ids) < 3 {
		t.Fatalf("person binds %d", len(ids))
	}

	reversed := slices.Clone(ids)
	slices.Reverse(reversed)
	out, err := ReorderSubjectTypeProperties(marshalProto(t, &engine.ReorderSubjectTypePropertiesRequest{
		ProjectDir: dir, UserId: userID, SubjectTypeId: personID, PropertyIds: reversed,
	}))
	if err != nil {
		t.Fatal(err)
	}
	var resp engine.ReorderSubjectTypePropertiesResponse
	if err := proto.Unmarshal(out, &resp); err != nil {
		t.Fatal(err)
	}
	var got []string
	for _, p := range resp.Properties {
		got = append(got, p.GetProperty().GetId())
	}
	if !slices.Equal(got, reversed) {
		t.Fatalf("response order %v, want %v", got, reversed)
	}
	assertLatestAuditAction(t, dir, "reorder_subject_type_properties")

	_, err = ReorderSubjectTypeProperties(marshalProto(t, &engine.ReorderSubjectTypePropertiesRequest{
		ProjectDir: dir, UserId: userID, SubjectTypeId: personID, PropertyIds: reversed[1:],
	}))
	var ae *apperr.Error
	if !errors.As(err, &ae) || ae.Code() != apperr.CodeSubjectVocabInvalid {
		t.Fatalf("short list: %v", err)
	}
	if !slices.Equal(list(), reversed) {
		t.Fatal("a refused reorder moved the order")
	}
}

func TestAssignRemoveSubjectTypePropertyAreAudited(t *testing.T) {
	dir, userID, _, personID := subjectFixture(t)
	created, err := CreateProperty(marshalProto(t, &engine.CreatePropertyRequest{
		ProjectDir: dir, UserId: userID, Label: "Burial Ground", ValueType: "text",
	}))
	if err != nil {
		t.Fatal(err)
	}
	var prop engine.CreatePropertyResponse
	if err := proto.Unmarshal(created, &prop); err != nil {
		t.Fatal(err)
	}
	if _, err := AssignSubjectTypeProperty(marshalProto(t, &engine.AssignSubjectTypePropertyRequest{
		ProjectDir: dir, UserId: userID, SubjectTypeId: personID, PropertyId: prop.Property.GetId(),
	})); err != nil {
		t.Fatal(err)
	}
	assertLatestAuditAction(t, dir, "assign_subject_type_property")
	if _, err := RemoveSubjectTypeProperty(marshalProto(t, &engine.RemoveSubjectTypePropertyRequest{
		ProjectDir: dir, UserId: userID, SubjectTypeId: personID, PropertyId: prop.Property.GetId(),
	})); err != nil {
		t.Fatal(err)
	}
	assertLatestAuditAction(t, dir, "remove_subject_type_property")
}

// The workspace sends propertymeta.Types, field for field and in order.
func TestGetPropertiesWorkspaceValueTypes(t *testing.T) {
	dir, _, _, _ := subjectFixture(t)
	var got engine.GetPropertiesWorkspaceResponse
	mustRPC(t, GetPropertiesWorkspace, &engine.GetPropertiesWorkspaceRequest{ProjectDir: dir}, &got)
	if len(got.ValueTypes) != len(propertymeta.Types) {
		t.Fatalf("value_types %d, want %d", len(got.ValueTypes), len(propertymeta.Types))
	}
	for i, want := range propertymeta.Types {
		r := got.ValueTypes[i]
		if r.GetValueType() != want.ValueType || r.GetResearcherCreatable() != want.ResearcherCreatable || r.GetSingleOnly() != want.SingleOnly || r.GetNegatable() != want.Negatable {
			t.Errorf("value_types[%d] = %+v, want %+v", i, r, want)
		}
	}
	for _, r := range got.ValueTypes {
		switch r.GetValueType() {
		case "boolean":
			if !r.GetResearcherCreatable() || r.GetNegatable() {
				t.Errorf("boolean rule = %+v, want creatable and not negatable", r)
			}
		case "text":
			if !r.GetNegatable() {
				t.Errorf("text rule = %+v, want negatable", r)
			}
		}
	}
}

// presentationRow is one subject type's presentation as the Swift fixture helper reads it.
type presentationRow struct {
	TypeKey                  string `json:"typeKey"`
	L10nKey                  string `json:"l10nKey"`
	IconSymbol               string `json:"iconSymbol"`
	Role                     string `json:"role"`
	Placeable                bool   `json:"placeable"`
	PaletteSort              int32  `json:"paletteSort"`
	RequiresCitationAtCreate bool   `json:"requiresCitationAtCreate"`
	Label                    string `json:"label"`
}

type presentationsFile struct {
	Types []presentationRow `json:"types"`
}

// TestSubjectTypePresentationsFile pins testdata/subject_type_presentations.json, which the
// macOS tests read as the presentations Go sends, to subjectvocab through the handler's mapping.
func TestSubjectTypePresentationsFile(t *testing.T) {
	types := subjectvocab.AllTypes()
	slices.SortFunc(types, func(a, b subjectvocab.TypeInfo) int {
		if a.PaletteSort != b.PaletteSort {
			return a.PaletteSort - b.PaletteSort
		}
		return strings.Compare(a.Key, b.Key)
	})
	var want presentationsFile
	for _, info := range types {
		p := subjectTypePresentationProto(info)
		want.Types = append(want.Types, presentationRow{
			TypeKey: p.GetTypeKey(), L10nKey: p.GetL10NKey(), IconSymbol: p.GetIconSymbol(), Role: p.GetRole(),
			Placeable: p.GetPlaceable(), PaletteSort: p.GetPaletteSort(),
			RequiresCitationAtCreate: p.GetRequiresCitationAtCreate(), Label: p.GetLabel(),
		})
	}
	goldenfile.JSON(t, "testdata/subject_type_presentations.json", want)
}

// A new Property and the types ticked for it are one write: one revision, or
// nothing at all.
func TestCreatePropertyWithTypesIsOneWrite(t *testing.T) {
	unknown := uuid.Must(uuid.NewV7()).String()
	cases := []struct {
		name    string
		types   func(person, place string) []string
		wantErr func(error) bool
		listsOn []string // keys of the types that list the new Property
	}{
		{name: "person and place", types: func(person, place string) []string { return []string{person, place} }, listsOn: []string{"person", "place"}},
		{name: "unknown type", types: func(person, _ string) []string { return []string{person, unknown} }, wantErr: func(err error) bool {
			var ae *apperr.Error
			return errors.As(err, &ae) && ae.Code() == apperr.CodeSubjectVocabInvalid
		}},
		{name: "malformed id", types: func(person, _ string) []string { return []string{person, "nope"} }, wantErr: func(err error) bool { return errors.Is(err, errInvalidID) }},
		{name: "no types", types: func(_, _ string) []string { return nil }},
		{name: "repeated type", types: func(person, _ string) []string { return []string{person, person} }, listsOn: []string{"person"}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			dir, userID, _, _ := subjectFixture(t)
			person := subjectTypeIDByKey(t, dir, "person")
			place := subjectTypeIDByKey(t, dir, "place")
			beforeRev := latestRevision(t, dir)
			before := map[string][]string{"person": bindingIDsForType(t, dir, person), "place": bindingIDsForType(t, dir, place)}
			var got engine.CreatePropertyResponse
			err := rpc(t, CreateProperty, &engine.CreatePropertyRequest{
				ProjectDir: dir, UserId: userID, Label: "Burial Ground", ValueType: "text", SubjectTypeIds: tc.types(person, place),
			}, &got)
			if tc.wantErr != nil {
				if err == nil || !tc.wantErr(err) {
					t.Fatalf("err = %v, want the refusal", err)
				}
				var ws engine.GetPropertiesWorkspaceResponse
				mustRPC(t, GetPropertiesWorkspace, &engine.GetPropertiesWorkspaceRequest{ProjectDir: dir}, &ws)
				for _, p := range ws.Properties {
					if p.GetKey() == "burial-ground" {
						t.Fatal("a refused save left the Property made")
					}
				}
				if !slices.Equal(bindingIDsForType(t, dir, person), before["person"]) {
					t.Fatal("a refused save changed the person bindings")
				}
				if latestRevision(t, dir) != beforeRev {
					t.Fatal("a refused save wrote a revision")
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			id := got.GetProperty().GetId()
			if rev := latestRevision(t, dir); rev != beforeRev+1 {
				t.Fatalf("revision %d, want %d", rev, beforeRev+1)
			}
			assertLatestAuditAction(t, dir, "create_property")
			if lists := got.GetEffects().GetLists(); !slices.Equal(lists, []string{"property_vocabulary"}) {
				t.Fatalf("lists %v, want [property_vocabulary]", lists)
			}
			wantTypes := []string{"property create"}
			for range tc.listsOn {
				wantTypes = append(wantTypes, "subject_type_property create")
			}
			gotTypes := latestRevisionTypes(t, dir)
			slices.Sort(gotTypes)
			slices.Sort(wantTypes)
			if !slices.Equal(gotTypes, wantTypes) {
				t.Fatalf("revision changes %v, want %v", gotTypes, wantTypes)
			}
			for key, typeID := range map[string]string{"person": person, "place": place} {
				n := 0
				for _, b := range bindingIDsForType(t, dir, typeID) {
					if b == id {
						n++
					}
				}
				want := 0
				if slices.Contains(tc.listsOn, key) {
					want = 1
				}
				if n != want {
					t.Fatalf("%s lists the Property %d times, want %d", key, n, want)
				}
			}
		})
	}
}
