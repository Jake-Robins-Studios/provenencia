package writes

import (
	"go/ast"
	"go/parser"
	"go/token"
	"path"
	"sort"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/internal/gosrc"
)

type beginKind int

const (
	// beginSetup is a create- or open-time function that begins its own
	// transaction: the catalog is not yet serving a write or a read.
	beginSetup beginKind = iota + 1
	// beginTestSupport is a fixture in a folder whose name ends in "test".
	beginTestSupport
)

type beginEntry struct {
	kind beginKind
	why  string
}

// beginAllowed names every function under core/database/<pkg>/ and outside
// core/writes that begins a transaction, by path#Func (path#Type.Method).
var beginAllowed = map[string]beginEntry{
	"core/database/autoreconciler/autoreconciler.go#EnsureCatalog":                                    {beginSetup, "rebuilds the stale cache on open"},
	"core/database/autoreconciler/autoreconcilertest/autoreconcilertest.go#AssertCacheMatchesRebuild": {beginTestSupport, "compares the cache to a rebuild"},
	"core/database/evidencegraphs/evidencegraphs.go#EnsureRefs":                                       {beginSetup, "mints missing refs on open"},
	"core/database/evidencegraphs/evidencegraphstest/scaleseed.go#NewScaleSeed":                       {beginTestSupport, "seeds the scale fixture"},
	"core/database/graphcache/graphcachetest/graphcachetest.go#Canon.Members":                         {beginTestSupport, "seeds a handle's members"},
	"core/database/graphcache/graphcachetest/graphcachetest.go#Canon.Date":                            {beginTestSupport, "stores a kept date"},
	"core/database/namealiases/add.go#AddProductNicknames":                                            {beginSetup, "no caller; S18-30 deletes it"},
	"core/database/namealiases/namealiases.go#Install":                                                {beginSetup, "catalog create"},
	"core/database/nameformats/registry.go#Install":                                                   {beginSetup, "catalog create"},
	"core/database/searchindex/searchindex.go#EnsureCatalog":                                          {beginSetup, "rebuilds the index on open"},
	"core/database/searchindex/searchindextest/searchindextest.go#AssertDocsMatchRebuild":             {beginTestSupport, "compares documents to a rebuild"},
}

// beginSite is one function (or the package level, key "rel#") and whether
// its body calls Begin or BeginTx.
type beginSite struct {
	key    string
	begins bool
}

// beginSites emits one site per top-level function of f, and one keyed "rel#"
// for a Begin outside any function.
func beginSites(rel string, f *ast.File) []beginSite {
	var sites []beginSite
	pkgLevel := false
	for _, decl := range f.Decls {
		fn, ok := decl.(*ast.FuncDecl)
		if !ok {
			if callsBegin(decl) {
				pkgLevel = true
			}
			continue
		}
		name := fn.Name.Name
		if fn.Recv != nil && len(fn.Recv.List) == 1 {
			name = recvName(fn.Recv.List[0].Type) + "." + name
		}
		sites = append(sites, beginSite{key: rel + "#" + name, begins: fn.Body != nil && callsBegin(fn.Body)})
	}
	if pkgLevel {
		sites = append(sites, beginSite{key: rel + "#", begins: true})
	}
	return sites
}

// recvName is a receiver's base type name, without * or type parameters.
func recvName(e ast.Expr) string {
	for {
		switch x := e.(type) {
		case *ast.StarExpr:
			e = x.X
		case *ast.IndexExpr:
			e = x.X
		case *ast.IndexListExpr:
			e = x.X
		case *ast.ParenExpr:
			e = x.X
		case *ast.Ident:
			return x.Name
		default:
			return ""
		}
	}
}

func callsBegin(n ast.Node) bool {
	found := false
	ast.Inspect(n, func(n ast.Node) bool {
		sel, ok := n.(*ast.SelectorExpr)
		if ok && sel.Sel != nil && (sel.Sel.Name == "Begin" || sel.Sel.Name == "BeginTx") {
			found = true
		}
		return !found
	})
	return found
}

// checkBegin returns, sorted, each beginning site not in allowed, each
// beginTestSupport row outside a folder whose name ends in "test", and each
// allowed key with no beginning site (stale).
func checkBegin(sites []beginSite, allowed map[string]beginEntry) []string {
	var out []string
	begun := map[string]bool{}
	for _, s := range sites {
		if !s.begins {
			continue
		}
		begun[s.key] = true
		if _, ok := allowed[s.key]; !ok {
			out = append(out, "unlisted: "+s.key)
		}
	}
	for key, e := range allowed {
		if !begun[key] {
			out = append(out, "stale: "+key)
		}
		if e.kind == beginTestSupport && !inTestFolder(key) {
			out = append(out, "test support outside a *test folder: "+key)
		}
	}
	sort.Strings(out)
	return out
}

func inTestFolder(key string) bool {
	file, _, _ := strings.Cut(key, "#")
	for _, seg := range strings.Split(path.Dir(file), "/") {
		if strings.HasSuffix(seg, "test") {
			return true
		}
	}
	return false
}

// TestBeginOnlyInDatabaseAndWrites fails when a non-test function under
// core/database/<pkg>/, or anywhere outside core/database and core/writes,
// calls Begin or BeginTx and is not a named row of beginAllowed. A read uses
// Catalog.Read, a write uses writes.Run; the two row kinds are the rest.
// Files directly in core/database/ (the root opener, Read, the migrator) and
// in core/writes/ are exempt.
func TestBeginOnlyInDatabaseAndWrites(t *testing.T) {
	var sites []beginSite
	for _, file := range gosrc.Files(t, "core", "api") {
		if strings.HasSuffix(file.Rel, "_test.go") ||
			path.Dir(file.Rel) == "core/database" || strings.HasPrefix(file.Rel, "core/writes/") {
			continue
		}
		f, err := parser.ParseFile(token.NewFileSet(), file.Path, nil, 0)
		if err != nil {
			t.Fatal(err)
		}
		sites = append(sites, beginSites(file.Rel, f)...)
	}
	if bad := checkBegin(sites, beginAllowed); len(bad) > 0 {
		t.Fatalf("transactions begun outside Catalog.Read and writes.Run:\n%s", strings.Join(bad, "\n"))
	}
}

func TestBeginGuardRules(t *testing.T) {
	tests := []struct {
		name    string
		rel     string
		src     string
		allowed map[string]beginEntry
		want    []string
	}{
		{"unlisted", "p/x.go", "package p\nfunc F() { db.Begin() }", nil, []string{"unlisted: p/x.go#F"}},
		{"listed", "p/x.go", "package p\nfunc F() { db.Begin() }",
			map[string]beginEntry{"p/x.go#F": {beginSetup, "x"}}, nil},
		{"stale", "p/x.go", "package p\nfunc F() { }",
			map[string]beginEntry{"p/x.go#F": {beginSetup, "x"}}, []string{"stale: p/x.go#F"}},
		{"package level", "p/x.go", "package p\nvar _ = db.Begin", nil, []string{"unlisted: p/x.go#"}},
		{"test support in a test folder", "p/ptest/x.go", "package ptest\nfunc (k *K) M() { db.BeginTx(ctx, nil) }",
			map[string]beginEntry{"p/ptest/x.go#K.M": {beginTestSupport, "x"}}, nil},
		{"test support elsewhere", "p/x.go", "package p\nfunc (k *K) M() { db.BeginTx(ctx, nil) }",
			map[string]beginEntry{"p/x.go#K.M": {beginTestSupport, "x"}},
			[]string{"test support outside a *test folder: p/x.go#K.M"}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			f, err := parser.ParseFile(token.NewFileSet(), tt.rel, tt.src, 0)
			if err != nil {
				t.Fatal(err)
			}
			got := checkBegin(beginSites(tt.rel, f), tt.allowed)
			if strings.Join(got, "|") != strings.Join(tt.want, "|") {
				t.Fatalf("got %v want %v", got, tt.want)
			}
		})
	}
}
