package catalogsession_test

import (
	"go/ast"
	"go/parser"
	"go/token"
	"os"
	"path"
	"slices"
	"strconv"
	"strings"
	"testing"

	_ "github.com/Jake-Robins-Studios/provenencia/core/database/canonlinks"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/conclusionsummaries"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/evidencelayer"
	"github.com/Jake-Robins-Studios/provenencia/core/database/graphcache"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/graphfill"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/namealiases"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/nameformats"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/promotealign"
	_ "github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/internal/doctable"
	"github.com/Jake-Robins-Studios/provenencia/core/internal/gosrc"
)

// TestCacheDocListsEveryEntry holds docs/catalog-caches.md to the cache
// registry both ways: every registered entry has a row in the "Registry
// entries" table, every row names a registered entry, and each row's Lifetime
// and Cap equal the entry's. This package imports every owner
// (TestCacheDocSeesEveryOwner proves it), so its registry is the app's. A PR
// that registers a cache adds its row in the same change.
func TestCacheDocListsEveryEntry(t *testing.T) {
	rows := doctable.Columns(t, "../../docs/catalog-caches.md", "Registry entries", "Lifetime", "Cap")
	entries := graphcache.Entries()
	if len(entries) == 0 {
		t.Fatal("no cache entry is registered")
	}
	registered := map[string]bool{}
	for _, e := range entries {
		registered[e.Name] = true
		row, ok := rows[e.Name]
		if !ok {
			t.Errorf("cache entry %s has no row in docs/catalog-caches.md (## Registry entries)", e.Name)
			continue
		}
		if row[0] != e.Lifetime.String() {
			t.Errorf("cache entry %s: the doc's Lifetime is %q, the registry's %q", e.Name, row[0], e.Lifetime)
		}
		if want := capText(e); row[1] != want {
			t.Errorf("cache entry %s: the doc's Cap is %q, the registry's %q", e.Name, row[1], want)
		}
	}
	for name := range rows {
		if !registered[name] {
			t.Errorf("docs/catalog-caches.md names cache entry %s, which nothing registers", name)
		}
	}
}

// capText is an entry's Cap as the doc writes it: "none" for a whole entry,
// else the number with thousands commas.
func capText(e graphcache.EntryInfo) string {
	if e.Whole {
		return "none"
	}
	s := strconv.Itoa(e.Cap)
	for i := len(s) - 3; i > 0; i -= 3 {
		s = s[:i] + "," + s[i:]
	}
	return s
}

// TestCacheDocSeesEveryOwner holds this file's imports to the packages that
// register a cache: a package under core/ or api/ that calls
// graphcache.RegisterKeyed or RegisterWhole is imported here, so the registry
// this package reads is the app's.
func TestCacheDocSeesEveryOwner(t *testing.T) {
	owners := map[string]bool{}
	for _, file := range gosrc.Files(t, "core", "api") {
		if strings.HasSuffix(file.Rel, "_test.go") {
			continue
		}
		src, err := os.ReadFile(file.Path)
		if err != nil {
			t.Fatal(err)
		}
		if strings.Contains(string(src), "graphcache.RegisterKeyed(") || strings.Contains(string(src), "graphcache.RegisterWhole(") {
			owners[gosrc.Module+path.Dir(file.Rel)] = true
		}
	}
	if len(owners) == 0 {
		t.Fatal("no package registers a cache")
	}
	file, err := parser.ParseFile(token.NewFileSet(), "cache_doc_test.go", nil, parser.ImportsOnly)
	if err != nil {
		t.Fatal(err)
	}
	imported := map[string]bool{}
	for _, imp := range file.Imports {
		imported[strings.Trim(imp.Path.Value, `"`)] = true
	}
	for owner := range owners {
		if !imported[owner] {
			t.Errorf("cache_doc_test.go does not import %s, which registers a cache", owner)
		}
	}
}

// TestCacheDocListsProcessCaches holds the "Process caches" table to the
// package-level sync.Map vars in non-test Go under core/ and api/, both ways,
// each named <package>.<var>.
func TestCacheDocListsProcessCaches(t *testing.T) {
	rows := doctable.FirstColumn(t, "../../docs/catalog-caches.md", "Process caches")
	var found []string
	fset := token.NewFileSet()
	for _, file := range gosrc.Files(t, "core", "api") {
		if strings.HasSuffix(file.Rel, "_test.go") {
			continue
		}
		parsed, err := parser.ParseFile(fset, file.Path, nil, 0)
		if err != nil {
			t.Fatal(err)
		}
		for _, decl := range parsed.Decls {
			gen, ok := decl.(*ast.GenDecl)
			if !ok || gen.Tok != token.VAR {
				continue
			}
			for _, spec := range gen.Specs {
				vs := spec.(*ast.ValueSpec)
				if !isSyncMap(vs.Type) {
					continue
				}
				for _, name := range vs.Names {
					found = append(found, parsed.Name.Name+"."+name.Name)
				}
			}
		}
	}
	if len(found) == 0 {
		t.Fatal("no package-level sync.Map found")
	}
	for _, name := range found {
		if !slices.Contains(rows, name) {
			t.Errorf("sync.Map %s has no row in docs/catalog-caches.md (## Process caches)", name)
		}
	}
	for _, row := range rows {
		if !slices.Contains(found, row) {
			t.Errorf("docs/catalog-caches.md names process cache %s, which no package declares", row)
		}
	}
}

func isSyncMap(expr ast.Expr) bool {
	sel, ok := expr.(*ast.SelectorExpr)
	if !ok || sel.Sel.Name != "Map" {
		return false
	}
	pkg, ok := sel.X.(*ast.Ident)
	return ok && pkg.Name == "sync"
}
