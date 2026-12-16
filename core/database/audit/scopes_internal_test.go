package audit

import (
	"errors"
	"go/ast"
	"go/parser"
	"go/token"
	"strconv"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/catalogmodel"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/internal/gosrc"
)

// TestResolversCoverEveryEntityType parses non-test Go under core/ for every
// audited entity type a hand-built writer names (EntityType: "…" literals and
// the first string-literal argument of rowchange.Created, rowchange.Updated and
// rowchange.Deleted), and adds the entity of every catalog table storedrow
// reads through, which comes from effects by construction so the test only
// checks that effects.AuditedTable accepts it. Each wants an audited effect, so
// a new audited table is recorded instead of failing at runtime. An entity whose
// effect is Unaudited is committed without a revision and is left out of an
// audited change list.
func TestResolversCoverEveryEntityType(t *testing.T) {
	found := map[string]string{}
	for _, file := range gosrc.Files(t, "core") {
		if strings.HasSuffix(file.Rel, "_test.go") {
			continue
		}
		f, err := parser.ParseFile(token.NewFileSet(), file.Path, nil, 0)
		if err != nil {
			t.Fatal(err)
		}
		ast.Inspect(f, func(n ast.Node) bool {
			switch x := n.(type) {
			case *ast.KeyValueExpr:
				if k, ok := x.Key.(*ast.Ident); ok && k.Name == "EntityType" {
					if s, ok := stringLit(x.Value); ok {
						found[s] = file.Rel
					}
				}
			case *ast.CallExpr:
				// rowchange.Created|Updated|Deleted(entity, id, ...)
				sel, ok := x.Fun.(*ast.SelectorExpr)
				if !ok || len(x.Args) == 0 {
					return true
				}
				pkg, ok := sel.X.(*ast.Ident)
				if !ok || pkg.Name != "rowchange" {
					return true
				}
				switch sel.Sel.Name {
				case "Created", "Updated", "Deleted":
					if s, ok := stringLit(x.Args[0]); ok {
						found[s] = file.Rel
					}
				}
			}
			return true
		})
	}
	for _, tbl := range catalogmodel.Tables {
		if et, ok := effects.EntityOf(tbl.Name); ok {
			found[et] = "effects table " + tbl.Name
		}
	}
	if len(found) < 10 {
		t.Fatalf("found only %d entity types; parser walk broken? %v", len(found), found)
	}
	for et, path := range found {
		if _, _, err := effects.AuditedTable(et); err != nil {
			t.Errorf("entity type %q (%s) has no effect entry: %v", et, path, err)
		}
	}
}

func stringLit(e ast.Expr) (string, bool) {
	lit, ok := e.(*ast.BasicLit)
	if !ok || lit.Kind != token.STRING {
		return "", false
	}
	s, err := strconv.Unquote(lit.Value)
	return s, err == nil
}

func TestRecordRejectsUnknownEntity(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = c.Close() })
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = tx.Rollback() }()
	_, err = Record(tx, Revision{ActionType: "x", CreatedAt: "2026-10-04T00:00:00Z", Changes: []rowchange.Change{{
		EntityType: "mystery", EntityID: []byte{9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9}, Action: rowchange.ActionCreate, Fields: map[string]rowchange.FieldDiff{},
	}}}, effects.Set{})
	if !errors.Is(err, ErrInvalid) {
		t.Fatalf("want ErrInvalid got %v", err)
	}
}
