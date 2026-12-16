package ffi

import (
	"fmt"
	"os"
	"path/filepath"
	"reflect"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/apperr"
	"github.com/Jake-Robins-Studios/provenencia/core/autoreconcile"
	"github.com/Jake-Robins-Studios/provenencia/core/citationformat"
	"github.com/Jake-Robins-Studios/provenencia/core/connectrules"
	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/deleteimpact"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/properties"
	"github.com/Jake-Robins-Studios/provenencia/core/database/propertyterms"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectpositions"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab"
	"github.com/Jake-Robins-Studios/provenencia/core/database/subjectvocab/subjectvocabtest"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/graphalign"
	"github.com/Jake-Robins-Studios/provenencia/core/ingest/mediatypes"
	"github.com/Jake-Robins-Studios/provenencia/core/kinship"
	"github.com/Jake-Robins-Studios/provenencia/core/locator"
	"github.com/Jake-Robins-Studios/provenencia/core/matchregistry"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/objectpath"
	"github.com/Jake-Robins-Studios/provenencia/core/onboarding"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
	"github.com/Jake-Robins-Studios/provenencia/core/raster"
	"github.com/Jake-Robins-Studios/provenencia/core/search"
	"github.com/Jake-Robins-Studios/provenencia/core/slug"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
)

// The app reads Go's wire vocabulary, and mirrors some of Go's rules and
// limits, through Swift files this test reads. A rename or a changed rule or
// limit on either side fails here, not as a silently missing badge, row or
// match, or a wrongly refused input.
const (
	swiftVocabulary                 = "../../macos/App/Platform/ConclusionVocabulary.swift"
	swiftL10n                       = "../../macos/App/Platform/L10n.swift"
	swiftCitationComposerAuthoring  = "../../macos/App/Features/CitationComposer/CitationComposerAuthoring.swift"
	swiftConnectionSentenceRegistry = "../../macos/App/Features/Catalog/Connect/ConnectionSentenceRegistry.swift"
	swiftValueKinds                 = "../../macos/App/Platform/InterpretationValueKinds.swift"
	swiftMarks                      = "../../macos/App/DesignSystem/Recipes/Marks/PVMark.swift"
	swiftGenealogyStore             = "../../macos/App/Platform/GenealogyStore.swift"
	swiftGraphKinds                 = "../../macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift"
	swiftKindDescriptors            = "../../macos/App/Features/Workspace/Session/PrimaryKindDescriptor.swift"
	swiftCatalogMut                 = "../../macos/App/Features/Workspace/Session/CatalogMutation.swift"
	swiftSearchKind                 = "../../macos/App/Platform/CatalogSearchKind.swift"
	swiftNamePartType               = "../../macos/App/Platform/NamePartType.swift"
	swiftWorkspaceLocation          = "../../macos/App/Features/Workspace/WorkspaceLocation.swift"
	swiftWorkspaceSection           = "../../macos/App/Features/Workspace/WorkspaceSection.swift"
	swiftLevel                      = "../../macos/App/Platform/Level.swift"
	swiftCitationVocabulary         = "../../macos/App/Platform/CitationFormatVocabulary.swift"

	swiftRegionGeometry     = "../../macos/App/Features/ArtifactViewer/ArtifactRegionGeometry.swift"
	swiftProjectFiles       = "../../macos/App/Platform/ProjectFiles.swift"
	swiftTextMatch          = "../../macos/App/Platform/TextMatch.swift"
	swiftFakeStore          = "../../macos/App/Platform/FakeStore.swift"
	swiftFieldSlug          = "../../macos/App/Platform/FieldSlug.swift"
	swiftProjectSlug        = "../../macos/App/Platform/ProjectSlug.swift"
	swiftThumbnailCache     = "../../macos/App/Platform/ThumbnailCache.swift"
	swiftEvidencePlacement  = "../../macos/App/Features/Catalog/Connect/EvidenceGraphPlacement.swift"
	swiftBoundedImageDecode = "../../macos/App/Platform/BoundedImageDecode.swift"
)

// swiftOnlySurfaces are the SourceSurface cases Go never opens: Promote is a
// Swift-only place.
var swiftOnlySurfaces = []string{"promote"}

// swiftEnumBody returns the source between `enum <name>` and its closing
// brace at column 0.
func swiftEnumBody(t *testing.T, path, name string) string {
	t.Helper()
	b, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	src := string(b)
	start := strings.Index(src, "enum "+name)
	if start < 0 {
		start = strings.Index(src, "final class "+name)
	}
	if start < 0 {
		t.Fatalf("%s: no enum or final class %s", path, name)
	}
	end := strings.Index(src[start:], "\n}\n")
	if end < 0 {
		t.Fatalf("%s: enum %s does not close", path, name)
	}
	return src[start : start+end]
}

// namedTerms collects "Enum.name" from the first two groups of each match of re in src.
func namedTerms(re *regexp.Regexp, src string) map[string]bool {
	named := map[string]bool{}
	for _, m := range re.FindAllStringSubmatch(src, -1) {
		named[m[1]+"."+m[2]] = true
	}
	return named
}

// reportUnnamedTerms fails once for each constant of the term enums in
// swiftVocabulary that named lacks; missing is the "has no …" text.
func reportUnnamedTerms(t *testing.T, enums []struct{ enum, property string }, named map[string]bool, missing string) {
	t.Helper()
	for _, tc := range enums {
		enumBody := swiftEnumBody(t, swiftVocabulary, tc.enum)
		for _, m := range swiftNamedKey.FindAllStringSubmatch(enumBody, -1) {
			if !named[tc.enum+"."+m[1]] {
				t.Errorf("Swift %s.%s (%s term %q) %s", tc.enum, m[1], tc.property, m[2], missing)
			}
		}
	}
}

// swiftFuncBody returns the source from `signature` to the brace that closes
// its body.
func swiftFuncBody(t *testing.T, path, signature string) string {
	t.Helper()
	b, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	src := string(b)
	start := strings.Index(src, signature)
	if start < 0 {
		t.Fatalf("%s: no %s", path, signature)
	}
	open := strings.Index(src[start:], "{")
	if open < 0 {
		t.Fatalf("%s: %s has no body", path, signature)
	}
	depth := 0
	for i := start + open; i < len(src); i++ {
		switch src[i] {
		case '{':
			depth++
		case '}':
			depth--
			if depth == 0 {
				return src[start : i+1]
			}
		}
	}
	t.Fatalf("%s: %s does not close", path, signature)
	return ""
}

var (
	swiftFixturePair = regexp.MustCompile(`\("((?:[^"\\]|\\.)*)", "((?:[^"\\]|\\.)*)"\)`)
	swiftFoldEntry   = regexp.MustCompile(`"(.)": "([^"\\]+)"`)
	viaHeadingKey    = regexp.MustCompile(`"([a-z_.]+)": LocalizedStringResource`)
)

// swiftArrayLiteral returns the array literal assigned to `static let <name>`
// inside an enum body: from its `= [` to the `]` alone on a line indented as
// the `static let` line is, so a literal holding its own brackets reads whole.
func swiftArrayLiteral(t *testing.T, body, name string) string {
	t.Helper()
	start := strings.Index(body, "static let "+name)
	if start < 0 {
		t.Fatalf("no static let %s", name)
	}
	open := strings.Index(body[start:], "= [")
	if open < 0 {
		t.Fatalf("static let %s is not an array literal", name)
	}
	lineStart := strings.LastIndex(body[:start], "\n") + 1
	indent := body[lineStart:start]
	if trimmed := strings.TrimLeft(indent, " "); trimmed != "" {
		indent = indent[:len(indent)-len(trimmed)] // modifiers such as `private` before `static`
	}
	rest := body[start+open:]
	end := strings.Index(rest, "\n"+indent+"]")
	if end < 0 {
		t.Fatalf("static let %s does not close", name)
	}
	return rest[:end]
}

// decodeSwiftStringLiteral decodes Swift string-literal escapes in `s` (the
// capture inside the quotes, not including the quotes).
func decodeSwiftStringLiteral(s string) (string, error) {
	var out strings.Builder
	for i := 0; i < len(s); {
		if s[i] != '\\' {
			out.WriteByte(s[i])
			i++
			continue
		}
		i++
		if i >= len(s) {
			return "", fmt.Errorf("trailing backslash")
		}
		switch s[i] {
		case '\\':
			out.WriteByte('\\')
			i++
		case '"':
			out.WriteByte('"')
			i++
		case '\'':
			out.WriteByte('\'')
			i++
		case 'n':
			out.WriteByte('\n')
			i++
		case 'r':
			out.WriteByte('\r')
			i++
		case 't':
			out.WriteByte('\t')
			i++
		case '0':
			out.WriteByte(0)
			i++
		case 'u':
			i++
			if i >= len(s) || s[i] != '{' {
				return "", fmt.Errorf("unknown escape")
			}
			i++
			start := i
			for i < len(s) && s[i] != '}' {
				c := s[i]
				if (c < '0' || c > '9') && (c < 'a' || c > 'f') && (c < 'A' || c > 'F') {
					return "", fmt.Errorf("unknown escape")
				}
				i++
			}
			if i >= len(s) || i-start == 0 || i-start > 8 {
				return "", fmt.Errorf("unknown escape")
			}
			n, err := strconv.ParseUint(s[start:i], 16, 32)
			if err != nil {
				return "", fmt.Errorf("unknown escape")
			}
			out.WriteRune(rune(n))
			i++ // closing '}'
		default:
			return "", fmt.Errorf("unknown escape")
		}
	}
	return out.String(), nil
}

// readSwiftFixturePairs returns the ("a", "b") literal pairs of the array
// `static let <decl>` in `enum <enum>`, decoding Swift string escapes in each
// capture.
func readSwiftFixturePairs(t *testing.T, path, enum, decl string) ([][2]string, error) {
	t.Helper()
	literal := swiftArrayLiteral(t, swiftEnumBody(t, path, enum), decl)
	var out [][2]string
	for _, m := range swiftFixturePair.FindAllStringSubmatch(literal, -1) {
		a, err := decodeSwiftStringLiteral(m[1])
		if err != nil {
			return nil, fmt.Errorf("%s: fixture decode: %w", path, err)
		}
		b, err := decodeSwiftStringLiteral(m[2])
		if err != nil {
			return nil, fmt.Errorf("%s: fixture decode: %w", path, err)
		}
		out = append(out, [2]string{a, b})
	}
	if len(out) == 0 {
		return nil, fmt.Errorf("%s: %s.%s has no fixture pairs", path, enum, decl)
	}
	return out, nil
}

func swiftFixturePairs(t *testing.T, path, enum, decl string) [][2]string {
	t.Helper()
	out, err := readSwiftFixturePairs(t, path, enum, decl)
	if err != nil {
		t.Fatal(err)
	}
	return out
}

func TestSwiftFixturePairsReadsFinalClass(t *testing.T) {
	path := filepath.Join(t.TempDir(), "C.swift")
	src := "final class C: P {\n    static let fixtures: [(String, String)] = [\n        (\"a\", \"b c\"),\n    ]\n}\n"
	if err := os.WriteFile(path, []byte(src), 0o600); err != nil {
		t.Fatal(err)
	}
	got := swiftFixturePairs(t, path, "C", "fixtures")
	if want := [][2]string{{"a", "b c"}}; !reflect.DeepEqual(got, want) {
		t.Fatalf("got %v want %v", got, want)
	}
}

func TestSwiftFixturePairsDecodesEscapes(t *testing.T) {
	tests := []struct {
		name    string
		array   string
		want    [][2]string
		wantErr string
	}{
		{
			name:  "plain pairs",
			array: `("a", "b"), ("C d", "cd")`,
			want:  [][2]string{{"a", "b"}, {"C d", "cd"}},
		},
		{
			name:  "unicode escape",
			array: `("Grandma\u{2019}s album code", "grandmas-album-code")`,
			want:  [][2]string{{"Grandma\u2019s album code", "grandmas-album-code"}},
		},
		{
			name:  "backslash and quote",
			array: `("Robins\\Family", "robins-family"), ("Robins\"Family", "robins-family")`,
			want:  [][2]string{{`Robins\Family`, "robins-family"}, {`Robins"Family`, "robins-family"}},
		},
		{
			name:    "unknown escape",
			array:   `("a", "b\x00")`,
			wantErr: "unknown escape",
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			path := filepath.Join(t.TempDir(), "E.swift")
			src := "enum E {\n    static let fixtures: [(a: String, b: String)] = [\n        " +
				tt.array + ",\n    ]\n}\n"
			if err := os.WriteFile(path, []byte(src), 0o600); err != nil {
				t.Fatal(err)
			}
			got, err := readSwiftFixturePairs(t, path, "E", "fixtures")
			if tt.wantErr != "" {
				if err == nil || !strings.Contains(err.Error(), tt.wantErr) {
					t.Fatalf("got %v, %v; want an error containing %q", got, err, tt.wantErr)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			if !reflect.DeepEqual(got, tt.want) {
				t.Fatalf("got %v want %v", got, tt.want)
			}
		})
	}
}

func TestFakeStoreTypeIdentifiersMatchGo(t *testing.T) {
	var swiftTypes []string
	for _, p := range swiftFixturePairs(t, swiftFakeStore, "FakeStore", "imageTypeIdentifierFixtures") {
		swiftTypes = append(swiftTypes, p[0])
		if want := strings.Join(mediatypes.TypeIdentifiers(p[0]), " "); p[1] != want {
			t.Errorf("FakeStore.imageTypeIdentifierFixtures %q: Swift says %q, Go says %q", p[0], p[1], want)
		}
	}
	sort.Strings(swiftTypes)
	if want := mediatypes.ImageMediaTypes(); !reflect.DeepEqual(swiftTypes, want) {
		t.Errorf("FakeStore image media types %v; Go's table has %v", swiftTypes, want)
	}
}

func TestSwiftFieldSlugMirrorsKebab(t *testing.T) {
	for _, p := range swiftFixturePairs(t, swiftFieldSlug, "FieldSlug", "fixtures") {
		want := slug.Kebab(p[0])
		if want != p[1] {
			t.Errorf("FieldSlug.fixtures %q: Swift says %q, Go Kebab says %q", p[0], p[1], want)
		}
	}
}

func TestSwiftProjectSlugMirrorsFolderName(t *testing.T) {
	for _, p := range swiftFixturePairs(t, swiftProjectSlug, "ProjectSlug", "folderNameFixtures") {
		want, err := onboarding.FolderName(p[0])
		if err != nil {
			want = ""
		}
		if want != p[1] {
			t.Errorf("ProjectSlug.folderNameFixtures %q: Swift says %q, Go FolderName says %q", p[0], p[1], want)
		}
	}
}

// installedCatalog is a fresh catalog with the seeded vocabulary installed,
// closed when the test ends.
func installedCatalog(t *testing.T) *database.Catalog {
	t.Helper()
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	if err := subjectvocabtest.Install(c); err != nil {
		t.Fatal(err)
	}
	return c
}

func matches(re *regexp.Regexp, body string) []string {
	var out []string
	for _, m := range re.FindAllStringSubmatch(body, -1) {
		out = append(out, m[1])
	}
	sort.Strings(out)
	return out
}

func sorted(in ...string) []string {
	out := append([]string(nil), in...)
	sort.Strings(out)
	return out
}

var (
	wireCase  = regexp.MustCompile(`case "([a-z_.]*)": self = `)
	staticLet = regexp.MustCompile(`static let \w+ = "([^"]*)"`)
	// swiftNamedKey reads `static let spouse = "spouse"`; swiftInverseEntry reads `parent: child,`.
	swiftNamedKey     = regexp.MustCompile(`static let (\w+) = "([^"]*)"`)
	swiftInverseEntry = regexp.MustCompile(`(?m)^\s+(\w+): (\w+),\s*$`)
	// wordingCase reads `case (SeededPropertyKey.role, SeededRoleTerm.spouse): return roleSpouse`
	// and `return .placePartOf`; sentenceRow reads `namedTermSentence(.placeRelationship, SeededPlaceRelationshipTypeTerm.partOf, …`,
	// so a plain `Sentence(` row does not satisfy a composer-worded term.
	wordingCase = regexp.MustCompile(`case \(SeededPropertyKey\.\w+, (Seeded\w+Term)\.(\w+)\): return \.?(\w+)`)
	sentenceRow = regexp.MustCompile(`namedTermSentence\(\s*\.\w+,\s*(Seeded\w+Term)\.(\w+),`)
	// lifeLineCase reads `case SeededEventTypeTerm.marriage: return marriage` in L10n.LifeLine.copy.
	lifeLineCase = regexp.MustCompile(`case (SeededEventTypeTerm)\.(\w+): return`)
	rawCase      = regexp.MustCompile(`(?m)^\s+case (\w+)\s*$`)
	// sectionCase reads `case persons` and `case sourceTypes = "source-types"`: the raw value of each case.
	sectionCase = regexp.MustCompile(`(?m)^\s+case (?:\w+ = ")?([\w-]+)"?\s*$`)
	// descriptorStatic reads `static let person = PrimaryKindDescriptor(copy: .person, namingPropertyKey: SeededPropertyKey.name, section: .persons, pageSections: ConclusionPageSection.allCases)`,
	// or `namingPropertyKey: nil` and `pageSections: []`: the kind, the SeededPropertyKey member and the section case.
	descriptorStatic = regexp.MustCompile(`static let (\w+) = PrimaryKindDescriptor\(copy: \.\w+, namingPropertyKey: (?:SeededPropertyKey\.(\w+)|nil), section: \.(\w+), pageSections: (?:ConclusionPageSection\.allCases|\[\])\)`)
	unrecogniz       = regexp.MustCompile(`case unrecognized\(String\)`)
	listCase         = regexp.MustCompile(`case \w+ = "([a-z_.]+)"`)
	subjectMark      = regexp.MustCompile(`case \w+ = "(subject_[a-z_]+)"`)
)

// citationBuiltinNames is level.name of every built-in placeholder, sorted.
func citationBuiltinNames() []string {
	var out []string
	for _, b := range citationformat.Builtins() {
		out = append(out, string(b.Level)+"."+b.Name)
	}
	sort.Strings(out)
	return out
}

// subjectMarkSymbols is the sorted IconSymbol of every registry subject type;
// Swift's PVMarkKey(subjectTypeKey:) builds "subject_<key>" and needs a case
// for each.
func subjectMarkSymbols() []string {
	var out []string
	for _, info := range subjectvocab.AllTypes() {
		out = append(out, info.Presentation.IconSymbol)
	}
	sort.Strings(out)
	return out
}

// partTypeKeys is every product name part type key; Swift's NamePartType
// decodes name parts with them.
func partTypeKeys() []string {
	var out []string
	for _, info := range namevalue.PartTypes() {
		out = append(out, info.Key)
	}
	return out
}

// strs converts a typed key slice to its wire strings.
func strs[T ~string](xs []T) []string {
	out := make([]string, len(xs))
	for i, x := range xs {
		out[i] = string(x)
	}
	return out
}

// searchKinds is the sorted Kind of every searchable kind in the registry.
func searchKinds() []string {
	var out []string
	for _, spec := range search.Registry {
		out = append(out, spec.Kind)
	}
	return sorted(out...)
}

func TestSwiftVocabularyMatchesGo(t *testing.T) {
	tests := []struct {
		name string
		path string
		enum string
		re   *regexp.Regexp
		want []string
	}{
		{
			name: "field states", path: swiftVocabulary, enum: "ReconciledState", re: wireCase,
			want: sorted(string(autoreconcile.StateEmpty), string(autoreconcile.StateSingle), string(autoreconcile.StateMerged),
				string(autoreconcile.StateMixed), string(autoreconcile.StateMultiple), string(autoreconcile.StateConcluded)),
		},
		{
			name: "outcome reasons", path: swiftVocabulary, enum: "ReconcilerReason", re: wireCase,
			want: sorted(string(autoreconcile.ReasonKept), string(autoreconcile.ReasonFolded), string(autoreconcile.ReasonOutvoted),
				string(autoreconcile.ReasonWeak), string(autoreconcile.ReasonDenied), string(autoreconcile.ReasonProvisional),
				string(autoreconcile.ReasonNoEvidence), string(autoreconcile.ReasonAgainst)),
		},
		{
			name: "promote reasons", path: swiftVocabulary, enum: "PromoteMoveReason", re: wireCase,
			want: sorted(string(graphalign.ReasonNeighborPlaced), string(graphalign.ReasonNeighborMoved),
				string(graphalign.ReasonNeighborReleased)),
		},
		{
			name: "promote connection outcomes", path: swiftVocabulary, enum: "PromoteConnectionOutcome", re: wireCase,
			want: sorted(strs(graphalign.ConnectionOutcomes())...),
		},
		{
			name: "evidence graph unlink reasons", path: swiftVocabulary, enum: "EvidenceGraphUnlinkReason", re: wireCase,
			want: sorted(apperr.CodeEvidenceGraphsArtifactInUse, apperr.CodeEvidenceGraphsLastArtifact),
		},
		{
			name: "engine error codes", path: swiftVocabulary, enum: "EngineErrorCode", re: wireCase,
			want: sorted(apperr.CodeArtifactsFileAlreadyAttached, apperr.CodeConclusionDetailsNotFound, apperr.CodePromoteStale, apperr.CodeSourceMetadataInvalid, apperr.CodeSourcesNotFound, apperr.CodeSourceTypesDuplicateKey, apperr.CodeWritesSavedNotRead),
		},
		{
			name: "cascade vias", path: swiftVocabulary, enum: "DeleteImpactCascadeVia", re: wireCase,
			want: sorted(deleteimpact.CascadeVias()...),
		},
		{
			name: "promote row targets", path: swiftVocabulary, enum: "PromoteTargetCode", re: wireCase,
			want: sorted("", string(graphalign.TargetHandle), string(graphalign.TargetNew), string(graphalign.TargetSkip)),
		},
		{
			name: "date qualifiers", path: swiftVocabulary, enum: "DateQualifier", re: staticLet,
			want: sorted(datevalue.QualifierABT, datevalue.QualifierBEF, datevalue.QualifierAFT),
		},
		{
			name: "value types", path: swiftValueKinds, enum: "PropertyValueType", re: rawCase,
			want: sorted(propertymeta.ValueTypes()...),
		},
		{
			name: "source surfaces", path: swiftWorkspaceLocation, enum: "SourceSurface", re: rawCase,
			want: sorted(append([]string{workspacelocation.SurfacePage, workspacelocation.SurfaceGraph, workspacelocation.SurfaceCitationComposer}, swiftOnlySurfaces...)...),
		},
		{
			// Files is a retired section id (WorkspaceSection.legacyIDs), not a case.
			name: "workspace sections", path: swiftWorkspaceSection, enum: "WorkspaceSection", re: sectionCase,
			want: sorted(workspacelocation.Sources, workspacelocation.SourceTypes, workspacelocation.Metadata, workspacelocation.Properties,
				workspacelocation.Persons, workspacelocation.Events, workspacelocation.Places, workspacelocation.Organizations),
		},
		{
			name: "cardinality", path: swiftValueKinds, enum: "PropertyCardinality", re: rawCase,
			want: sorted(propertymeta.CardinalitySingle, propertymeta.CardinalityMultiple),
		},
		{
			name: "name part types", path: swiftNamePartType, enum: "NamePartType", re: listCase,
			want: sorted(partTypeKeys()...),
		},
		{
			name: "primary kinds", path: swiftGraphKinds, enum: "EvidencePrimaryKind", re: rawCase,
			want: sorted(vocabkey.PrimaryKinds()...),
		},
		{
			name: "bridge kinds", path: swiftGraphKinds, enum: "EvidenceBridgeKind", re: sectionCase,
			want: sorted(connectrules.BridgeTypeKeys()...),
		},
		{
			name: "levels", path: swiftLevel, enum: "Level", re: rawCase,
			want: sorted(strs(vocabkey.Levels())...),
		},
		{
			name: "citation forms", path: swiftCitationVocabulary, enum: "CitationForm", re: rawCase,
			want: sorted(strs(citationformat.Forms())...),
		},
		{
			name: "citation options", path: swiftCitationVocabulary, enum: "CitationOption", re: rawCase,
			want: sorted(strs(citationformat.Options())...),
		},
		{
			name: "citation diagnostic codes", path: swiftCitationVocabulary, enum: "CitationDiagnosticCode", re: listCase,
			want: sorted(strs(citationformat.DiagnosticCodes())...),
		},
		{
			name: "citation format character limit", path: swiftCitationVocabulary, enum: "CitationFormatLimit",
			re:   regexp.MustCompile(`static let maxCharacters = (\d+)`),
			want: []string{strconv.Itoa(citationformat.MaxFormatChars)},
		},
		{
			name: "citation built-ins", path: swiftCitationVocabulary, enum: "CitationBuiltin", re: listCase,
			want: citationBuiltinNames(),
		},
		{
			name: "catalog-wide lists", path: swiftCatalogMut, enum: "CatalogList", re: listCase,
			want: sorted(strs(effects.Lists)...),
		},
		{
			name: "catalog reads", path: swiftCatalogMut, enum: "CatalogRead", re: listCase,
			want: sorted(strs(effects.Reads)...),
		},
		{
			name: "deleted entities", path: swiftCatalogMut, enum: "CatalogDeletedEntity", re: listCase,
			want: effects.DeletedEntities(),
		},
		{
			name: "search kinds", path: swiftSearchKind, enum: "CatalogSearchKind", re: listCase,
			want: searchKinds(),
		},
		{
			name: "subject marks", path: swiftMarks, enum: "PVMarkKey", re: subjectMark,
			want: subjectMarkSymbols(),
		},
		{
			name: "region point cap", path: swiftRegionGeometry, enum: "ArtifactRegionGeometry",
			re:   regexp.MustCompile(`static let maxRegionPoints = (\d+)`),
			want: []string{strconv.Itoa(locator.MaxRegionPoints)},
		},
		{
			name: "objects folder", path: swiftProjectFiles, enum: "ProjectFiles",
			re:   regexp.MustCompile(`static let objectsDir = "(\w+)"`),
			want: []string{objectpath.Dir},
		},
		{
			name: "thumbnail decode edge", path: swiftThumbnailCache, enum: "ThumbnailDecodePolicy",
			re:   regexp.MustCompile(`static let maxDeclaredEdge = (\d+)`),
			want: []string{strconv.Itoa(raster.MaxEdgeLimit)},
		},
		{
			name: "thumbnail decode bytes", path: swiftThumbnailCache, enum: "ThumbnailDecodePolicy",
			re:   regexp.MustCompile(`static let maxDecodeBytes = (\d+)`),
			want: []string{strconv.Itoa(raster.MaxDecodeBytes)},
		},
		{
			name: "evidence grid cell limit", path: swiftEvidencePlacement, enum: "EvidenceGraphPlacement",
			re:   regexp.MustCompile(`static let cellLimit: Int64 = (\d+)`),
			want: []string{strconv.FormatInt(subjectpositions.MaxCell, 10)},
		},
		{
			name: "viewer decode pixels", path: swiftBoundedImageDecode, enum: "BoundedImageDecode",
			re:   regexp.MustCompile(`static let maxDecodePixels = (\d+)`),
			want: []string{strconv.Itoa(raster.MaxDecodePixels)},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			body := swiftEnumBody(t, tt.path, tt.enum)
			if got := matches(tt.re, body); strings.Join(got, ",") != strings.Join(tt.want, ",") {
				t.Fatalf("Swift %s %q, Go %q", tt.enum, got, tt.want)
			}
		})
	}
	t.Run("connect rule fixture", func(t *testing.T) {
		// FakeStore's CatalogConnectRule.productMatrix is the hand-kept double of connectrules.All().
		b, err := os.ReadFile(swiftGenealogyStore)
		if err != nil {
			t.Fatal(err)
		}
		src := string(b)
		start := strings.Index(src, "struct CatalogConnectRule")
		if start < 0 {
			t.Fatal("no struct CatalogConnectRule")
		}
		seeded := map[string]string{}
		for _, m := range swiftNamedKey.FindAllStringSubmatch(swiftEnumBody(t, swiftVocabulary, "SeededPropertyKey"), -1) {
			seeded[m[1]] = m[2]
		}
		literal := swiftArrayLiteral(t, src[start:], "productMatrix")
		ruleRE := regexp.MustCompile(`(?s)CatalogConnectRule\(\s*fromTypeKey: "([^"]*)", toTypeKey: "([^"]*)",\s*` +
			`bridgeTypeKey: "([^"]*)", edgePropertyKeys: \[([^\]]*)\],\s*disambiguation: (SeededPropertyKey\.\w+|"[^"]*"), refuse: (true|false)` +
			`(?:,\s*edges: \[(.*?)\])?\s*\)`)
		edgeRE := regexp.MustCompile(`propertyKey: "([^"]*)", endpointTypeKey: "([^"]*)"`)
		describe := func(from, to, bridge, props, disamb string, refuse bool, edges []string) string {
			return fmt.Sprintf("%s>%s bridge=%q props=[%s] disamb=%q refuse=%t edges=%v",
				from, to, bridge, props, disamb, refuse, edges)
		}
		var got []string
		for _, m := range ruleRE.FindAllStringSubmatch(literal, -1) {
			disamb := strings.Trim(m[5], `"`)
			if name, ok := strings.CutPrefix(m[5], "SeededPropertyKey."); ok {
				if disamb, ok = seeded[name]; !ok {
					t.Fatalf("productMatrix names SeededPropertyKey.%s, which does not exist", name)
				}
			}
			var props []string
			for _, k := range regexp.MustCompile(`"([^"]*)"`).FindAllStringSubmatch(m[4], -1) {
				props = append(props, k[1])
			}
			var edges []string
			for _, e := range edgeRE.FindAllStringSubmatch(m[7], -1) {
				edges = append(edges, e[1]+":"+e[2])
			}
			got = append(got, describe(m[1], m[2], m[3], strings.Join(props, ","), disamb, m[6] == "true", edges))
		}
		var want []string
		for _, r := range connectrules.All() {
			var props, edges []string
			for _, e := range r.Endpoints {
				props = append(props, e.PropertyKey)
				edges = append(edges, e.PropertyKey+":"+e.TypeKey)
			}
			disamb := r.Disambiguation
			if r.Refuse {
				disamb = ""
			}
			want = append(want, describe(r.FromTypeKey, r.ToTypeKey, r.BridgeTypeKey, strings.Join(props, ","), disamb, r.Refuse, edges))
		}
		sort.Strings(got)
		sort.Strings(want)
		if !reflect.DeepEqual(got, want) {
			t.Fatalf("CatalogConnectRule.productMatrix differs from connectrules.All():\nSwift %q\nGo    %q", got, want)
		}
	})
	t.Run("card naming keys", func(t *testing.T) {
		// Each descriptor's naming Property is the kind's title Property in Go. Go titles an event
		// through eventtitle, so its descriptor has none.
		b, err := os.ReadFile(swiftKindDescriptors)
		if err != nil {
			t.Fatal(err)
		}
		seeded := map[string]string{}
		for _, m := range swiftNamedKey.FindAllStringSubmatch(swiftEnumBody(t, swiftVocabulary, "SeededPropertyKey"), -1) {
			seeded[m[1]] = m[2]
		}
		got := map[string]string{}
		for _, m := range descriptorStatic.FindAllStringSubmatch(string(b), -1) {
			key := ""
			if m[2] != "" {
				var ok bool
				if key, ok = seeded[m[2]]; !ok {
					t.Fatalf("descriptor %s names SeededPropertyKey.%s, which does not exist", m[1], m[2])
				}
			}
			got[m[1]] = key
		}
		want := map[string]string{}
		for _, kind := range vocabkey.PrimaryKinds() {
			want[kind] = ""
			if kind == vocabkey.Event {
				continue
			}
			title, ok := vocabkey.TitleProperty(kind)
			if !ok {
				t.Fatalf("Go has no title Property for %s", kind)
			}
			want[kind] = string(title)
		}
		if !reflect.DeepEqual(got, want) {
			t.Fatalf("Swift naming keys %q, Go title Properties %q", got, want)
		}
	})
	t.Run("kind sections", func(t *testing.T) {
		// Each descriptor's section is the workspace section Go opens the kind in; the Conclude
		// cases' raw values are their names.
		b, err := os.ReadFile(swiftKindDescriptors)
		if err != nil {
			t.Fatal(err)
		}
		got := map[string]string{}
		for _, m := range descriptorStatic.FindAllStringSubmatch(string(b), -1) {
			got[m[1]] = m[3]
		}
		want := map[string]string{}
		for _, kind := range vocabkey.PrimaryKinds() {
			section, ok := workspacelocation.ConclusionSection(kind)
			if !ok {
				t.Fatalf("Go has no workspace section for %s", kind)
			}
			want[kind] = section
		}
		if !reflect.DeepEqual(got, want) {
			t.Fatalf("Swift kind sections %q, Go sections %q", got, want)
		}
	})
	t.Run("inbound vias", func(t *testing.T) {
		// Every inbound resource edge of Go has a heading in Swift, and no more.
		literal := swiftArrayLiteral(t, swiftEnumBody(t, swiftL10n, "DeleteImpact"), "viaFormats")
		var got []string
		for _, m := range viaHeadingKey.FindAllStringSubmatch(literal, -1) {
			got = append(got, m[1])
		}
		sort.Strings(got)
		if want := deleteimpact.ResourceInboundVias(); !reflect.DeepEqual(got, want) {
			t.Fatalf("Swift via headings %q, Go inbound vias %q", got, want)
		}
	})
	t.Run("states and reasons tolerate a value this build doesn't know", func(t *testing.T) {
		for _, enum := range []string{"ReconciledState", "ReconcilerReason", "PromoteMoveReason", "PromoteConnectionOutcome"} {
			if !unrecogniz.MatchString(swiftEnumBody(t, swiftVocabulary, enum)) {
				t.Fatalf("%s has no unrecognized case", enum)
			}
		}
	})
	t.Run("the product's origin is Go's", func(t *testing.T) {
		got := matches(staticLet, swiftEnumBody(t, swiftVocabulary, "CatalogOrigin"))
		want := []string{vocabkey.OriginProvenencia, vocabkey.OriginUser}
		if strings.Join(got, ",") != strings.Join(want, ",") {
			t.Fatalf("Swift CatalogOrigin %q, Go %q", got, want)
		}
	})
	t.Run("seeded Property keys are seeded", func(t *testing.T) {
		keys := matches(staticLet, swiftEnumBody(t, swiftVocabulary, "SeededPropertyKey"))
		if len(keys) == 0 {
			t.Fatal("no keys read")
		}
		c := installedCatalog(t)
		for _, key := range keys {
			if _, err := properties.Lookup(c, key, vocabkey.OriginProvenencia); err != nil {
				t.Errorf("Swift names %q, which is not a seeded Property: %v", key, err)
			}
		}
	})
	// The seeded terms the app names: a Swift constant for each, and the one wording table.
	seededTermEnums := []struct{ enum, property string }{
		{"SeededGenderTerm", "gender"},
		{"SeededSexAtBirthTerm", "sex_at_birth"},
		{"SeededRoleTerm", "role"},
		{"SeededEventTypeTerm", "event_type"},
		{"SeededRelationshipTypeTerm", "relationship_type"},
		{"SeededPlaceRelationshipTypeTerm", "place_relationship_type"},
		{"SeededMembershipRoleTerm", "membership_role"},
	}
	t.Run("seeded term keys are seeded", func(t *testing.T) {
		c := installedCatalog(t)
		for _, tc := range seededTermEnums {
			keys := matches(staticLet, swiftEnumBody(t, swiftVocabulary, tc.enum))
			if len(keys) == 0 {
				t.Fatalf("%s: no keys read", tc.enum)
			}
			prop, err := properties.Lookup(c, tc.property, vocabkey.OriginProvenencia)
			if err != nil {
				t.Fatal(err)
			}
			for _, key := range keys {
				if _, err := propertyterms.Lookup(c, prop.ID, key, vocabkey.OriginProvenencia); err != nil {
					t.Errorf("Swift names %s term %q, which is not seeded: %v", tc.property, key, err)
				}
			}
		}
	})
	t.Run("every seeded term is in Swift", func(t *testing.T) {
		c := installedCatalog(t)
		for _, tc := range seededTermEnums {
			have := map[string]bool{}
			for _, key := range matches(staticLet, swiftEnumBody(t, swiftVocabulary, tc.enum)) {
				have[key] = true
			}
			prop, err := properties.Lookup(c, tc.property, vocabkey.OriginProvenencia)
			if err != nil {
				t.Fatal(err)
			}
			terms, err := propertyterms.ListByProperty(c, prop.ID)
			if err != nil {
				t.Fatal(err)
			}
			for _, term := range terms {
				if term.Origin == vocabkey.OriginProvenencia && !have[term.Key] {
					t.Errorf("%s term %q is seeded in Go and has no constant in Swift %s", tc.property, term.Key, tc.enum)
				}
			}
		}
	})
	t.Run("every seeded term has wording", func(t *testing.T) {
		body := swiftFuncBody(t, swiftL10n, "static func resource(propertyKey")
		named := namedTerms(wordingCase, body)
		reportUnnamedTerms(t, seededTermEnums, named, "has no L10n.PropertyTerm resource")
	})
	// The terms whose wording the Citation composer holds in CitationComposerAuthoring.termWording.
	composerWordedTermEnums := []struct{ enum, property string }{
		{"SeededPlaceRelationshipTypeTerm", "place_relationship_type"},
	}
	t.Run("every composer-worded term has composer wording", func(t *testing.T) {
		body := swiftFuncBody(t, swiftCitationComposerAuthoring, "static func termWording(propertyKey")
		named := namedTerms(wordingCase, body)
		if len(named) == 0 {
			t.Fatal("termWording(propertyKey:termKey:): no wording cases read")
		}
		reportUnnamedTerms(t, composerWordedTermEnums, named, "has no CitationComposerAuthoring.termWording case")
	})
	t.Run("every spouse event type has life-line copy", func(t *testing.T) {
		body := swiftFuncBody(t, swiftL10n, "static func copy(eventTypeKey")
		named := namedTerms(lifeLineCase, body)
		if len(named) == 0 {
			t.Fatal("L10n.LifeLine.copy(eventTypeKey:origin:): no life-line cases read")
		}
		constants := swiftEnumBody(t, swiftVocabulary, "SeededEventTypeTerm")
		for _, eventType := range kinship.SpouseEventTypes() {
			found := false
			for _, m := range swiftNamedKey.FindAllStringSubmatch(constants, -1) {
				if m[2] == string(eventType) {
					found = true
					if !named["SeededEventTypeTerm."+m[1]] {
						t.Errorf("spouse event type %q (Swift SeededEventTypeTerm.%s) has no L10n.LifeLine.copy case", eventType, m[1])
					}
				}
			}
			if !found {
				t.Errorf("spouse event type %q has no constant in Swift SeededEventTypeTerm", eventType)
			}
		}
	})
	t.Run("every composer-worded term has a connection sentence", func(t *testing.T) {
		b, err := os.ReadFile(swiftConnectionSentenceRegistry)
		if err != nil {
			t.Fatal(err)
		}
		named := namedTerms(sentenceRow, string(b))
		if len(named) == 0 {
			t.Fatal("ConnectionSentenceRegistry: no sentence rows read")
		}
		reportUnnamedTerms(t, composerWordedTermEnums, named, "has no ConnectionSentenceRegistry.sentences row")
	})
	t.Run("every delete-impact kind has a noun", func(t *testing.T) {
		want := map[string]bool{"item": true}
		for _, table := range catalogmodel.Tables {
			if table.Kind != "" {
				want[string(table.Kind)] = true
			}
		}
		b, err := os.ReadFile(swiftL10n)
		if err != nil {
			t.Fatal(err)
		}
		got := map[string]bool{}
		for _, m := range regexp.MustCompile(`"deleteImpact\.kind\.(\w+)"`).FindAllStringSubmatch(string(b), -1) {
			got[m[1]] = true
		}
		if !reflect.DeepEqual(got, want) {
			names := func(set map[string]bool) []string {
				out := make([]string, 0, len(set))
				for k := range set {
					out = append(out, k)
				}
				sort.Strings(out)
				return out
			}
			t.Errorf("Swift deleteImpact.kind.<kind> keys differ from Go's catalogmodel kinds (plus item):\n swift %v\n go    %v", names(got), names(want))
		}
	})
	t.Run("the relationship inverse map is the seeded inverse", func(t *testing.T) {
		body := swiftEnumBody(t, swiftVocabulary, "SeededRelationshipTypeTerm")
		keyOf := map[string]string{}
		for _, m := range swiftNamedKey.FindAllStringSubmatch(body, -1) {
			keyOf[m[1]] = m[2]
		}
		got := map[string]string{}
		for _, m := range swiftInverseEntry.FindAllStringSubmatch(body, -1) {
			got[keyOf[m[1]]] = keyOf[m[2]]
		}
		if len(got) == 0 {
			t.Fatal("no inverse entries read")
		}
		c := installedCatalog(t)
		prop, err := properties.Lookup(c, "relationship_type", vocabkey.OriginProvenencia)
		if err != nil {
			t.Fatal(err)
		}
		want := map[string]string{}
		for _, key := range keyOf {
			term, err := propertyterms.Lookup(c, prop.ID, key, vocabkey.OriginProvenencia)
			if err != nil {
				t.Fatal(err)
			}
			// An undirected term reads the same from both ends.
			want[key] = key
			if term.Directed {
				want[key] = term.InverseKey
			}
		}
		if !reflect.DeepEqual(got, want) {
			t.Errorf("SeededRelationshipTypeTerm.inverse %v, seeded inverses %v", got, want)
		}
	})
}

// TestSwiftUsedByKindsAreVocabKinds pins that every kind Swift can ask GetUsedBy
// for is a delete-impact kind of the vocabulary bucket, the only kinds
// UsedByAll reads. Swift names a subset of them, so this is not an equal-set row.
func TestSwiftUsedByKindsAreVocabKinds(t *testing.T) {
	body := swiftEnumBody(t, swiftCatalogMut, "CatalogUsedByKind")
	kinds := []string{}
	for _, m := range listCase.FindAllStringSubmatch(body, -1) {
		kinds = append(kinds, m[1])
	}
	if len(kinds) == 0 {
		t.Fatal("no CatalogUsedByKind cases read")
	}
	for _, raw := range kinds {
		kind, err := deleteimpact.ParseKind(raw)
		if err != nil {
			t.Errorf("CatalogUsedByKind %q is not a delete-impact kind: %v", raw, err)
			continue
		}
		if !deleteimpact.UsedByKind(kind) {
			t.Errorf("CatalogUsedByKind %q is not a vocabulary-bucket kind UsedByAll reads", raw)
		}
	}
}

// TestSwiftDeleteImpactKindsAreDeleteImpactKinds pins that every kind Swift can send to
// GetDeleteImpact (DeleteImpactKind) is a kind the engine registers. Swift names the kinds
// it sends, so this is not an equal-set row.
func TestSwiftDeleteImpactKindsAreDeleteImpactKinds(t *testing.T) {
	body := swiftEnumBody(t, swiftGenealogyStore, "DeleteImpactKind")
	kinds := []string{}
	for _, m := range listCase.FindAllStringSubmatch(body, -1) {
		kinds = append(kinds, m[1])
	}
	if len(kinds) == 0 {
		t.Fatal("no DeleteImpactKind cases read")
	}
	for _, raw := range kinds {
		if _, err := deleteimpact.ParseKind(raw); err != nil {
			t.Errorf("DeleteImpactKind %q is not a delete-impact kind: %v", raw, err)
		}
	}
}

func TestSwiftTextMatchMirrorsTextKey(t *testing.T) {
	words := matchregistry.Default().Value.Words
	for _, p := range swiftFixturePairs(t, swiftTextMatch, "TextMatch", "fixtures") {
		want, ok := valuecompare.TextKey(p[0], valuecompare.Equivalent, words)
		if !ok {
			want = ""
		}
		if want != p[1] {
			t.Errorf("TextMatch.fixtures %q: Swift says %q, Go TextKey says %q", p[0], p[1], want)
		}
	}
	folds := map[rune]string{}
	for _, m := range swiftFoldEntry.FindAllStringSubmatch(swiftArrayLiteral(t, swiftEnumBody(t, swiftTextMatch, "TextMatch"), "letterFolds"), -1) {
		folds[[]rune(m[1])[0]] = m[2]
	}
	if !reflect.DeepEqual(folds, words.Folds) {
		t.Errorf("TextMatch.letterFolds %v, Go Words.Folds %v", folds, words.Folds)
	}
}
