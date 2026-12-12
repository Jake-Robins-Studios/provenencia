package search

import (
	"context"
	"errors"
	"fmt"
	"maps"
	"slices"
	"strings"
	"testing"
	"unicode"
	"unicode/utf8"

	"github.com/Jake-Robins-Studios/provenencia/core/database"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs"
	"github.com/Jake-Robins-Studios/provenencia/core/database/evidencegraphs/evidencegraphstest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/metadatafields"
	"github.com/Jake-Robins-Studios/provenencia/core/database/rowchange"
	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex"
	"github.com/Jake-Robins-Studios/provenencia/core/database/searchindex/searchindextest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sources"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes"
	"github.com/Jake-Robins-Studios/provenencia/core/database/sourcetypes/sourcetypestest"
	"github.com/Jake-Robins-Studios/provenencia/core/database/users"
	"github.com/Jake-Robins-Studios/provenencia/core/ref"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"
	"github.com/Jake-Robins-Studios/provenencia/core/workspacelocation"
	"github.com/Jake-Robins-Studios/provenencia/core/writes"
	"github.com/google/uuid"
)

func TestEmptyQueryReturnsNoHits(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "   "})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) != 0 {
		t.Fatalf("got %d hits", len(hits))
	}
}

func TestSearchRespectsCancelledContext(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "a monograph")
	if _, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Ilminster parish register",
		})
	}); err != nil {
		t.Fatal(err)
	}

	ctx, cancel := context.WithCancel(context.Background())
	cancel()

	_, err = DefaultEngine().Search(ctx, c, Query{Text: "Ilminster"})
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("Search() error = %v, want context.Canceled", err)
	}
}

func TestSearchRanksTitleOverDescriptionAndMapsLocation(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "a monograph")

	titleHit, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Ilminster parish register",
			Description:  "misc notes",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	descHit, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Other deed",
			Description:  "mentions the Ilminster area only here",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	_ = descHit

	hits, err := DefaultEngine().Search(context.Background(), c, Query{
		Text:     "Ilminster",
		Location: workspacelocation.Location{Section: workspacelocation.Sources},
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) < 2 {
		t.Fatalf("want >= 2 hits, got %d", len(hits))
	}
	if hits[0].Kind != KindSource || hits[0].ID != uuidString(titleHit.ID) {
		t.Fatalf("want title Source first, got %+v", hits[0])
	}
	if hits[0].MatchReason != "title" {
		t.Fatalf("match_reason %q", hits[0].MatchReason)
	}
	if hits[0].Location.Section != workspacelocation.Sources || hits[0].Location.SourceID != hits[0].ID {
		t.Fatalf("location %+v", hits[0].Location)
	}
	if hits[0].IconKey == "" {
		t.Fatal("expected source hit icon_key from type")
	}
	if !hits[0].rank.less(hits[1].rank) {
		t.Fatalf("title rank %+v should beat description %+v", hits[0].rank, hits[1].rank)
	}
}

// TestATitleWordOutranksARareDescriptionWord: a record titled with the common
// word comes before one that holds only the rarer word in a description.
func TestATitleWordOutranksARareDescriptionWord(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	for i := 0; i < 30; i++ {
		addSource(t, c, userID, typeID, fmt.Sprintf("Robins family letters %d", i), "", "")
	}
	addSource(t, c, userID, typeID, "Quiet title", "mentions Ilminster only here", "")

	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Robins Ilminster"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) != 31 {
		t.Fatalf("got %d hits, want 31", len(hits))
	}
	for i, h := range hits {
		isQuiet := h.Title == "Quiet title"
		if i < 30 && isQuiet || i == 30 && !isQuiet {
			t.Fatalf("hit %d is %q, want the thirty Robins Sources then Quiet title", i, h.Title)
		}
	}
}

func TestShorterTitleOutranksALongerTitle(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	short, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Jake Robins",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	long, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Engagement of Jake Robins and Amy Long",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Jake"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) < 2 || hits[0].ID != uuidString(short.ID) {
		t.Fatalf("shorter title should rank first, got %+v", hits)
	}
	if !hits[0].rank.less(hits[1].rank) || hits[1].ID != uuidString(long.ID) {
		t.Fatalf("ranks %+v", hits)
	}
}

// addSource creates a Source with an optional description and note.
func addSource(t testing.TB, c *database.Catalog, userID, typeID []byte, title, description, note string) sources.Source {
	t.Helper()
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: title, Description: description})
	})
	if err != nil {
		t.Fatal(err)
	}
	if note != "" {
		if _, _, err := writes.Run(c, writes.Op{Action: "create_source_note", UserID: userID}, func(tx *database.Tx) (sources.Note, []rowchange.Change, error) {
			return sources.AddNote(tx, userID, src.ID, note)
		}); err != nil {
			t.Fatal(err)
		}
	}
	return src
}

// titlesOf is the hits' titles, in order.
func titlesOf(hits []Hit) []string {
	out := make([]string, len(hits))
	for i, h := range hits {
		out[i] = h.Title
	}
	return out
}

// TestADescriptionMatchRanksBelowTitles: a field that holds the word only in
// its description follows the Sources titled with it, in its own section too.
func TestADescriptionMatchRanksBelowTitles(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	addSource(t, c, userID, typeID, "Robins", "", "")
	addSource(t, c, userID, typeID, "Robins Family Bible", "", "")
	if _, err := runFieldCreate(c, "Homepage", "text", "the Robins family website"); err != nil {
		t.Fatal(err)
	}
	for _, section := range []string{"", workspacelocation.Metadata} {
		hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Robins", Location: workspacelocation.Location{Section: section}})
		if err != nil {
			t.Fatal(err)
		}
		want := []string{"Robins", "Robins Family Bible", "Homepage"}
		if fmt.Sprint(titlesOf(hits)) != fmt.Sprint(want) {
			t.Fatalf("section %q: got %v, want %v", section, titlesOf(hits), want)
		}
	}
}

// TestATypoOnlyHitRanksBelowAWordMatch: a hit found only by similarity follows
// every hit that holds the typed word.
func TestATypoOnlyHitRanksBelowAWordMatch(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	addSource(t, c, userID, typeID, "Ilminster parish register", "", "")
	addSource(t, c, userID, typeID, "Ilminstr notes", "", "")
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Ilminstr"})
	if err != nil {
		t.Fatal(err)
	}
	want := []string{"Ilminstr notes", "Ilminster parish register"}
	if fmt.Sprint(titlesOf(hits)) != fmt.Sprint(want) {
		t.Fatalf("got %v, want %v", titlesOf(hits), want)
	}
}

// TestAFullerShareOutranksABetterField: both words in a note come before one
// word in a title.
func TestAFullerShareOutranksABetterField(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	addSource(t, c, userID, typeID, "John Jones", "", "")
	addSource(t, c, userID, typeID, "Quiet title", "", "John Smith")
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "John Smith"})
	if err != nil {
		t.Fatal(err)
	}
	want := []string{"Quiet title", "John Jones"}
	if fmt.Sprint(titlesOf(hits)) != fmt.Sprint(want) {
		t.Fatalf("got %v, want %v", titlesOf(hits), want)
	}
}

func TestSearchFindsTypesAndFields(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	seedUser(t, c)
	ty, err := runSourceTypeCreate(c, "Birth certificate", "civil record", "")
	if err != nil {
		t.Fatal(err)
	}
	field, err := runFieldCreate(c, "Publication date", "text", "when published")
	if err != nil {
		t.Fatal(err)
	}

	typeHits, err := DefaultEngine().Search(context.Background(), c, Query{
		Text:     "birth certificate",
		Location: workspacelocation.Location{Section: workspacelocation.SourceTypes},
	})
	if err != nil {
		t.Fatal(err)
	}
	foundType := false
	for _, h := range typeHits {
		if h.Kind == KindSourceType && h.ID == uuidString(ty.ID) {
			foundType = true
			if h.Location.TypeID != h.ID || h.Location.Section != workspacelocation.SourceTypes {
				t.Fatalf("type location %+v", h.Location)
			}
			if h.IconKey == "" {
				t.Fatal("expected type hit icon_key")
			}
		}
	}
	if !foundType {
		t.Fatalf("missing type hit in %+v", typeHits)
	}

	fieldHits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "publication"})
	if err != nil {
		t.Fatal(err)
	}
	foundField := false
	for _, h := range fieldHits {
		if h.Kind == KindMetadataField && h.ID == uuidString(field.ID) {
			foundField = true
			if h.Location.FieldID != h.ID {
				t.Fatalf("field location %+v", h.Location)
			}
		}
	}
	if !foundField {
		t.Fatalf("missing field hit in %+v", fieldHits)
	}
}

func TestTheSectionSortsItsKindFirst(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	seedUser(t, c)
	ty, err := runSourceTypeCreate(c, "SharedToken Type", "x", "")
	if err != nil {
		t.Fatal(err)
	}
	field, err := runFieldCreate(c, "SharedToken Field", "text", "")
	if err != nil {
		t.Fatal(err)
	}
	_ = ty
	_ = field

	onTypes, err := DefaultEngine().Search(context.Background(), c, Query{
		Text:     "SharedToken",
		Location: workspacelocation.Location{Section: workspacelocation.SourceTypes},
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(onTypes) < 2 {
		t.Fatalf("hits %d", len(onTypes))
	}
	if onTypes[0].Kind != KindSourceType {
		t.Fatalf("expected type first under types context, got %s", onTypes[0].Kind)
	}

	onFields, err := DefaultEngine().Search(context.Background(), c, Query{
		Text:     "SharedToken",
		Location: workspacelocation.Location{Section: workspacelocation.Metadata},
	})
	if err != nil {
		t.Fatal(err)
	}
	if onFields[0].Kind != KindMetadataField {
		t.Fatalf("expected field first under fields context, got %s", onFields[0].Kind)
	}
}

func TestNoteBodyRollsIntoSourceHit(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Quiet title",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	if _, _, err := writes.Run(c, writes.Op{Action: "create_source_note", UserID: userID}, func(tx *database.Tx) (sources.Note, []rowchange.Change, error) {
		return sources.AddNote(tx, userID, src.ID, "mentions Zemblanity only in the note")
	}); err != nil {
		t.Fatal(err)
	}
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Zemblanity"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) != 1 || hits[0].Kind != KindSource || hits[0].ID != uuidString(src.ID) {
		t.Fatalf("want Source hit for note text, got %+v", hits)
	}
	if hits[0].MatchReason != "notes" {
		t.Fatalf("match_reason %q", hits[0].MatchReason)
	}
}

func TestExactRefIsTopHit(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	target, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Quiet title",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	noise, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        target.Ref + " mentioned in title only",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	_ = noise

	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: target.Ref})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) < 1 {
		t.Fatal("expected hits")
	}
	if hits[0].ID != uuidString(target.ID) {
		t.Fatalf("want exact ref Source first, got %+v", hits[0])
	}
	if hits[0].MatchReason != "ref" {
		t.Fatalf("match_reason %q", hits[0].MatchReason)
	}
}

func TestPrefixRefPromotesSource(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	target, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Prefix target",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	_, _, err = writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Unrelated noise",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(target.Ref) < 6 {
		t.Fatalf("ref too short %q", target.Ref)
	}
	prefix := target.Ref[:6] // SRC-XX
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: prefix})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) < 1 || hits[0].ID != uuidString(target.ID) {
		t.Fatalf("want prefix Source first, got %+v", hits)
	}
	if hits[0].MatchReason != "ref" {
		t.Fatalf("match_reason %q", hits[0].MatchReason)
	}
}

func TestSharedTokenFindsSourceAndVocab(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	ty, err := runSourceTypeCreate(c, "SharedToken Type", "x", "")
	if err != nil {
		t.Fatal(err)
	}
	field, err := runFieldCreate(c, "SharedToken Field", "text", "")
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: ty.ID,
			Title:        "SharedToken Source",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	hits, err := DefaultEngine().Search(context.Background(), c, Query{
		Text:     "SharedToken",
		Location: workspacelocation.Location{Section: workspacelocation.Sources},
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) < 3 {
		t.Fatalf("want Source+type+field, got %+v", hits)
	}
	var sawSource, sawType, sawField bool
	for _, h := range hits {
		switch {
		case h.ID == uuidString(src.ID):
			sawSource = true
		case h.Kind == KindSourceType && h.ID == uuidString(ty.ID):
			sawType = true
		case h.Kind == KindMetadataField && h.ID == uuidString(field.ID):
			sawField = true
		}
	}
	if !sawSource || !sawType || !sawField {
		t.Fatalf("want source, type, and field, got %+v", hits)
	}
}

func TestMultiTokenPartialCoverageStillRetrieves(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	ty, err := runSourceTypeCreate(c, "Birth certificate", "civil record", "")
	if err != nil {
		t.Fatal(err)
	}
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: ty.ID,
			Title:        "John Smith's birth certificate",
		})
	})
	if err != nil {
		t.Fatal(err)
	}

	hits, err := DefaultEngine().Search(context.Background(), c, Query{
		Text:     "John Smith's birth certificate",
		Location: workspacelocation.Location{Section: workspacelocation.Sources},
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) < 1 || hits[0].ID != uuidString(src.ID) {
		t.Fatalf("want full Source first, got %+v", hits)
	}
	var sawType bool
	var typeIdx int
	for i, h := range hits {
		if h.Kind == KindSourceType && h.ID == uuidString(ty.ID) {
			sawType = true
			typeIdx = i
		}
	}
	if !sawType {
		t.Fatalf("partial-coverage type missing from %+v", hits)
	}
	if typeIdx == 0 {
		t.Fatalf("type should rank below fuller Source match")
	}
}

func TestNoteMatchReasonUsesSnippet(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Quiet title",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	if _, _, err := writes.Run(c, writes.Op{Action: "create_source_note", UserID: userID}, func(tx *database.Tx) (sources.Note, []rowchange.Change, error) {
		return sources.AddNote(tx, userID, src.ID, "mentions Zemblanity only in the note")
	}); err != nil {
		t.Fatal(err)
	}
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Zemblanity"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) != 1 {
		t.Fatalf("got %+v", hits)
	}
	if hits[0].MatchReason != "notes" {
		t.Fatalf("want match_reason notes, got %q", hits[0].MatchReason)
	}
	if !strings.Contains(strings.ToLower(hits[0].MatchSnippet), "zemblanity") {
		t.Fatalf("snippet should include token, got %q", hits[0].MatchSnippet)
	}
}

func TestSearchRecoversCommonTypo(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Ilminster parish register",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	_, _, err = writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Unrelated Somerset deed",
		})
	})
	if err != nil {
		t.Fatal(err)
	}

	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Ilminstr"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) == 0 {
		t.Fatal("expected typo to recover Ilminster")
	}
	if hits[0].ID != uuidString(src.ID) {
		t.Fatalf("want Ilminster Source first, got %+v", hits)
	}
}

func TestTighterTitleOutranksALongerExactTitle(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	exact, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Ilminster parish register",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	tighter, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Ilminsterish notes",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 20; i++ {
		if _, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
			return sources.Create(tx, userID, sources.CreateInput{
				SourceTypeID: typeID,
				Title:        fmt.Sprintf("Unrelated deed %d", i),
			})
		}); err != nil {
			t.Fatal(err)
		}
	}

	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Ilminster"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) < 2 || hits[0].ID != uuidString(tighter.ID) || hits[1].ID != uuidString(exact.ID) {
		t.Fatalf("tighter title should rank first, got %+v", hits)
	}
	if !hits[0].rank.less(hits[1].rank) {
		t.Fatalf("ranks %+v", hits)
	}
}

func TestSearchGarbageTypoDoesNotFlood(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	_, _, err = writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Ilminster parish register",
		})
	})
	if err != nil {
		t.Fatal(err)
	}

	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "zzzzqwerty"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) != 0 {
		t.Fatalf("garbage should not flood, got %+v", hits)
	}
}

func TestSearchAccentedPlaceTypo(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "München parish register",
		})
	})
	if err != nil {
		t.Fatal(err)
	}

	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "Munchen"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) == 0 || hits[0].ID != uuidString(src.ID) {
		t.Fatalf("accent fold / typo should find München, got %+v", hits)
	}
}

func TestFoldedQueryRanksLikeExact(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Montréal parish register"})
	})
	if err != nil {
		t.Fatal(err)
	}
	var ranks []rankKey
	for _, text := range []string{"Montreal", "Montréal"} {
		hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: text})
		if err != nil {
			t.Fatal(err)
		}
		if len(hits) == 0 || hits[0].ID != uuidString(src.ID) || hits[0].MatchReason != "title" {
			t.Fatalf("%q: want the Source first as a title hit, got %+v", text, hits)
		}
		ranks = append(ranks, hits[0].rank)
	}
	if ranks[0] != ranks[1] {
		t.Fatalf("ranks differ: Montreal %+v, Montréal %+v", ranks[0], ranks[1])
	}
}

// TestMatchFieldsJoinsWordBreaks: matching keys fields, so a token matches
// across a word break. Retrieval is not involved.
func TestMatchFieldsJoinsWordBreaks(t *testing.T) {
	spec, _ := kindSpec(KindSource)
	m, field := matchFields(spec, fieldsOf(t, spec, map[string]string{"title": "Sainte-Anne register"}), newQueryTokens([]string{"sainteanne"}, nil))
	if m.share != 1 || m.role != RoleTitle || field.Name != "title" {
		t.Fatalf("match %+v field %q", m, field.Name)
	}
}

// TestMatchFieldsMeasuresCover: the share of the words a field holds, the role of
// the best field, which field is named, and how much of that field the words
// cover.
func TestMatchFieldsMeasuresCover(t *testing.T) {
	spec, _ := kindSpec(KindSource)
	tests := []struct {
		name      string
		values    map[string]string
		query     []string
		want      fieldMatch
		wantField string
		kindWord  []bool
	}{
		{"whole title", map[string]string{"title": "Robins"}, []string{"robins"}, fieldMatch{share: 1, role: RoleTitle, cover: 1}, "title", nil},
		{"part of a title", map[string]string{"title": "Robins Family Bible"}, []string{"robins"}, fieldMatch{share: 1, role: RoleTitle, cover: 6.0 / 17}, "title", nil},
		{"cover is capped", map[string]string{"title": "Robins"}, []string{"rob", "robins"}, fieldMatch{share: 1, role: RoleTitle, cover: 1}, "title", nil},
		{"a repeated word counts once", map[string]string{"title": "Robins Bible"}, []string{"robins", "robins"}, fieldMatch{share: 1, role: RoleTitle, cover: 6.0 / 11}, "title", nil},
		{"a description", map[string]string{"title": "Quiet", "description": "the Robins line"}, []string{"robins"}, fieldMatch{share: 1, role: RoleDescriptor, cover: 6.0 / 13}, "description", nil},
		{"notes", map[string]string{"title": "Quiet", "notes": "Robins"}, []string{"robins"}, fieldMatch{share: 1, role: RoleBody, cover: 1}, "notes", nil},
		{"notes and a filename", map[string]string{"title": "Quiet", "notes": "Robins", "filename": "robins.pdf"}, []string{"robins"}, fieldMatch{share: 1, role: RoleBody, cover: 1}, "notes", nil},
		{"a filename", map[string]string{"title": "Quiet", "filename": "robins.pdf"}, []string{"robins"}, fieldMatch{share: 1, role: RoleBody, cover: 6.0 / 9}, "filename", nil},
		{"one word in the title, one in a note", map[string]string{"title": "Robins", "notes": "Ilminster"}, []string{"robins", "ilminster"}, fieldMatch{share: 1, role: RoleBody, cover: 1}, "notes", nil},
		{"a key read as a kind word and as text counts once", map[string]string{"title": "Org Bible"}, []string{"org", "o-rg"}, fieldMatch{share: 1, role: RoleTitle, cover: 3.0 / 8}, "title", []bool{true, false}},
		{"no match", map[string]string{"title": "Quiet"}, []string{"robins"}, fieldMatch{}, "", nil},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			m, field := matchFields(spec, fieldsOf(t, spec, tt.values), newQueryTokens(tt.query, tt.kindWord))
			if m != tt.want || field.Name != tt.wantField {
				t.Fatalf("match %+v field %q, want %+v field %q", m, field.Name, tt.want, tt.wantField)
			}
		})
	}
}

// TestMatchFieldsNamesTheFirstDeclaredField: a word held by two fields of one
// role is reported by the field the registry declares first.
func TestMatchFieldsNamesTheFirstDeclaredField(t *testing.T) {
	spec, _ := kindSpec(KindSourceType)
	values := map[string]string{"label": "Quiet", "key": "robins", "description": "robins"}
	m, field := matchFields(spec, fieldsOf(t, spec, values), newQueryTokens([]string{"robins"}, nil))
	if m.role != RoleDescriptor || field.Name != "key" {
		t.Fatalf("match %+v field %q, want a descriptor match named key", m, field.Name)
	}
}

// BenchmarkMatchFieldsSource is the per-candidate cost of matching one Source
// with long notes, the work done for every FTS candidate per query.
func BenchmarkMatchFieldsSource(b *testing.B) {
	spec, _ := kindSpec(KindSource)
	values := longSourceValues(21)
	q := newQueryTokens([]string{"robins"}, nil)
	fields := fieldsOf(b, spec, values)
	b.ReportAllocs()
	for b.Loop() {
		matchFields(spec, fields, q)
	}
}

// BenchmarkMatchFieldsKindWord is the per-candidate cost of a kind word beside
// a name: the field's spans are built where its key holds the kind word.
func BenchmarkMatchFieldsKindWord(b *testing.B) {
	spec, _ := kindSpec(KindSource)
	values := longSourceValues(105)
	for _, bench := range []struct {
		name     string
		tokens   []string
		kindWord []bool
	}{
		{"plain", []string{"robins"}, nil},
		{"kind word", []string{"robins", "event"}, []bool{false, true}},
	} {
		q := newQueryTokens(bench.tokens, bench.kindWord)
		fields := fieldsOf(b, spec, values)
		b.Run(bench.name, func(b *testing.B) {
			b.ReportAllocs()
			for b.Loop() {
				matchFields(spec, fields, q)
			}
		})
	}
}

// BenchmarkSearchCommonWord is a search whose word every Source holds: the
// cost of ordering all the candidates before the page is cut.
func BenchmarkSearchCommonWord(b *testing.B) {
	for _, n := range []int{1000, 4000} {
		b.Run(fmt.Sprint(n), func(b *testing.B) {
			c, err := database.Create(b.TempDir(), "t.provenencia")
			if err != nil {
				b.Fatal(err)
			}
			defer c.Close()
			userID := seedUser(b, c)
			typeID := seedType(b, c, "Book", "")
			for i := 0; i < n; i++ {
				addSource(b, c, userID, typeID, fmt.Sprintf("Robins family letters from Ilminster %d", i), "", "")
			}
			engine := DefaultEngine()
			b.ReportAllocs()
			b.ResetTimer()
			for b.Loop() {
				if _, err := engine.Search(context.Background(), c, Query{Text: "Robins letters"}); err != nil {
					b.Fatal(err)
				}
			}
		})
	}
}

// BenchmarkSearchCommonWordInNotes is a search whose word every Source holds
// only in a 10,000-character note: every candidate is a body-role match, and
// only the page builds snippets.
func BenchmarkSearchCommonWordInNotes(b *testing.B) {
	note := strings.Repeat(longNoteParagraph, 105)
	for _, n := range []int{1000, 3000} {
		b.Run(fmt.Sprint(n), func(b *testing.B) {
			c, err := database.Create(b.TempDir(), "t.provenencia")
			if err != nil {
				b.Fatal(err)
			}
			defer c.Close()
			userID := seedUser(b, c)
			typeID := seedType(b, c, "Book", "")
			for i := 0; i < n; i++ {
				addSource(b, c, userID, typeID, fmt.Sprintf("Parish letters %d", i), "", note)
			}
			engine := DefaultEngine()
			b.ReportAllocs()
			b.ResetTimer()
			for b.Loop() {
				if _, err := engine.Search(context.Background(), c, Query{Text: "robins"}); err != nil {
					b.Fatal(err)
				}
			}
		})
	}
}

// TestSnippetOnlyForThePage: with a limit, the hits on the page are the first
// hits of the order with no limit, each with its snippet.
func TestSnippetOnlyForThePage(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	for i := 0; i < 30; i++ {
		addSource(t, c, userID, typeID, fmt.Sprintf("Parish letters %02d", i), "", strings.Repeat("x ", i*7)+"Québec register")
	}
	engine := DefaultEngine()
	all, err := engine.Search(context.Background(), c, Query{Text: "quebec", Limit: 30})
	if err != nil {
		t.Fatal(err)
	}
	page, err := engine.Search(context.Background(), c, Query{Text: "quebec", Limit: 5})
	if err != nil {
		t.Fatal(err)
	}
	if len(all) != 30 || len(page) != 5 {
		t.Fatalf("%d hits unlimited, %d on the page", len(all), len(page))
	}
	for i, h := range page {
		if h.ID != all[i].ID {
			t.Fatalf("hit %d: %s on the page, %s unlimited", i, h.Title, all[i].Title)
		}
		if h.MatchReason != "notes" || !strings.Contains(h.MatchSnippet, "Québec") {
			t.Fatalf("hit %d: reason %q snippet %q", i, h.MatchReason, h.MatchSnippet)
		}
	}
}

func TestEnsureCatalogRebuildsAfterWipe(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "RebuildMe Parish",
		})
	})
	if err != nil {
		t.Fatal(err)
	}
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if err := searchindex.ClearAll(db); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.SetProjectionVersion(db, 0); err != nil {
		t.Fatal(err)
	}
	hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: "RebuildMe"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) != 0 {
		t.Fatalf("expected empty after wipe, got %+v", hits)
	}
	if err := searchindex.EnsureCatalog(c); err != nil {
		t.Fatal(err)
	}
	hits, err = DefaultEngine().Search(context.Background(), c, Query{Text: "RebuildMe"})
	if err != nil {
		t.Fatal(err)
	}
	if len(hits) != 1 || hits[0].ID != uuidString(src.ID) {
		t.Fatalf("after heal got %+v", hits)
	}
}

func TestTokenize(t *testing.T) {
	got := tokenize(`  John's "birth"  `)
	if len(got) != 2 || got[0] != "john's" && got[0] != "johns" {
		if !strings.Contains(strings.Join(got, " "), "john") {
			t.Fatalf("%v", got)
		}
	}
	if tokenize("") != nil {
		t.Fatal("empty")
	}
	for in, want := range map[string][]string{
		"smith\x00": {"smith"},
		"a\x00b":    {"a", "b"},
		"\x00":      nil,
	} {
		if got := tokenize(in); !slices.Equal(got, want) {
			t.Errorf("tokenize(%q) = %q, want %q", in, got, want)
		}
	}
}

// TestSearchSurvivesHostileQueries: a pasted control character, a quote or a
// run of dashes returns hits or none, never an FTS syntax error.
func TestSearchSurvivesHostileQueries(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Smith"})
	})
	if err != nil {
		t.Fatal(err)
	}
	for _, text := range []string{"smith\x00", "\x00", "a\x00b", `"`, "*", strings.Repeat("a-", 250), "rock-and-roll", "SRC-\x00"} {
		hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: text})
		if err != nil {
			t.Errorf("%q: %v", text, err)
			continue
		}
		if text == "smith\x00" && (len(hits) == 0 || hits[0].ID != uuidString(src.ID)) {
			t.Errorf("%q: want the Source, got %+v", text, hits)
		}
	}
}

// TestSnippetAround: the snippet is cut from the original text between
// letters, found with the match's own fold.
func TestSnippetAround(t *testing.T) {
	keys := func(kindWord []bool, tokens ...string) []queryKey {
		return newQueryTokens(tokens, kindWord).keys
	}
	const quebec = "Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802"
	long := strings.Repeat("x ", 2500) + "Québec" + strings.Repeat(" y", 2497)
	decomposed := "Registre de Que\u0301bec en 1802"
	tests := []struct {
		name   string
		value  string
		keys   []queryKey
		want   string
		maxLen int
	}{
		{"accented note", quebec, keys(nil, "quebec"), "…, née à Québec en 1802", 48},
		{"no key", strings.Repeat("abcdefghij", 6), nil, strings.Repeat("abcdefghij", 4) + "abcdefgh…", 48},
		{"a short value", "Robins", keys(nil, "zzz"), "Robins", 48},
		{"at the start", "Québec en 1802", keys(nil, "quebec"), "Québec en 1802", 48},
		{"the end is cut first", "Québec" + strings.Repeat(" y", 40), keys(nil, "quebec"), "Québec" + strings.Repeat(" y", 12) + "…", 48},
		{"a decomposed accent", decomposed, keys(nil, "quebec"), "…stre de Que\u0301bec en 1802", 48},
		{"a span over the limit keeps its start", "a" + strings.Repeat(" ", 60) + "b", keys(nil, "ab"), "a" + strings.Repeat(" ", 47) + "…", 48},
		{"a kind word is found after a name", "event register of the Robins family", keys([]bool{true, false}, "event", "robins"), "… of the Robins family", 48},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := snippetAround(tt.value, tt.keys, tt.maxLen)
			if got != tt.want {
				t.Fatalf("got %q, want %q", got, tt.want)
			}
			if !utf8.ValidString(got) {
				t.Fatalf("invalid UTF-8 %q", got)
			}
		})
	}
	t.Run("leading context leaves room for a fitting match", func(t *testing.T) {
		got := snippetAround("00000AAAA"+strings.Repeat(" ", 39)+"B", keys(nil, "ab"), 48)
		if k := searchindex.MatchKey(strings.Trim(got, "…")); !strings.Contains(k, "ab") {
			t.Fatalf("snippet %q lost the match", got)
		}
	})
	t.Run("a long note", func(t *testing.T) {
		got := snippetAround(long, keys(nil, "quebec"), 48)
		core := strings.Trim(got, "…")
		if !strings.HasPrefix(got, "…") || !strings.HasSuffix(got, "…") || utf8.RuneCountInString(core) > 48 || !strings.Contains(core, "Québec") {
			t.Fatalf("got %q", got)
		}
	})
	t.Run("a cut never parts a mark", func(t *testing.T) {
		for n := 1; n < 12; n++ {
			got := snippetAround(decomposed, keys(nil, "quebec"), n+8)
			if r, _ := utf8.DecodeRuneInString(strings.TrimPrefix(got, "…")); unicode.IsMark(r) {
				t.Fatalf("starts with a mark: %q", got)
			}
		}
	})
}

func seedUser(t testing.TB, c *database.Catalog) []byte {
	t.Helper()
	userID := []byte{16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1}
	r, err := ref.Mint(ref.PrefixUser)
	if err != nil {
		t.Fatal(err)
	}
	if err := users.Upsert(c, userID, "Jake", r); err != nil {
		t.Fatal(err)
	}
	return userID
}

func seedType(t testing.TB, c *database.Catalog, label, desc string) []byte {
	t.Helper()
	id, err := sourcetypestest.Upsert(c, sourcetypes.Type{
		Key: "book", Origin: vocabkey.OriginProvenencia, Label: label, Description: desc,
	})
	if err != nil {
		t.Fatal(err)
	}
	return id
}

func uuidString(id []byte) string {
	if len(id) != 16 {
		return ""
	}
	var u uuid.UUID
	copy(u[:], id)
	return u.String()
}

func runSourceTypeCreate(c *database.Catalog, label, description, iconKey string) (sourcetypes.Type, error) {
	got, _, err := writes.Run(c, writes.Op{Action: "create_source_type"},
		func(tx *database.Tx) (sourcetypes.Type, []rowchange.Change, error) {
			return sourcetypes.Create(tx, sourcetypes.CreateInput{Label: label, Description: description, IconKey: iconKey})
		})
	return got, err
}

func runFieldCreate(c *database.Catalog, label, dataType, description string) (metadatafields.Field, error) {
	got, _, err := writes.Run(c, writes.Op{Action: "create_metadata_field"},
		func(tx *database.Tx) (metadatafields.Field, []rowchange.Change, error) {
			return metadatafields.Create(tx, label, dataType, description, "")
		})
	return got, err
}

func TestFoldedSpellingsFindEveryKind(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Søby kirkebog"})
	})
	if err != nil {
		t.Fatal(err)
	}
	graph := evidencegraphstest.SoleGraph(t, c, src.ID)
	if _, err := writes.RunChanges(c, writes.Op{Action: "update_evidence_graph", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return evidencegraphs.Update(tx, userID, graph.ID, evidencegraphs.UpdateInput{Name: "Ærø household"})
	}); err != nil {
		t.Fatal(err)
	}
	st, err := runSourceTypeCreate(c, "Fødested", "", "")
	if err != nil {
		t.Fatal(err)
	}
	field, err := runFieldCreate(c, "Łódź parish", "text", "")
	if err != nil {
		t.Fatal(err)
	}
	for _, tt := range []struct{ query, kind, id string }{
		{"Soby", KindSource, uuidString(src.ID)},
		{"Aero", KindEvidenceGraph, uuidString(graph.ID)},
		{"Fodested", KindSourceType, uuidString(st.ID)},
		{"Lodz", KindMetadataField, uuidString(field.ID)},
	} {
		hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: tt.query})
		if err != nil {
			t.Fatal(err)
		}
		found := false
		for _, h := range hits {
			found = found || (h.Kind == tt.kind && h.ID == tt.id)
		}
		if !found {
			t.Errorf("%q: want a %s hit, got %+v", tt.query, tt.kind, hits)
		}
	}
}

func TestBuildMatchQueryAddsFoldedSpelling(t *testing.T) {
	for _, tt := range []struct {
		tokens []string
		or     bool
		want   string
	}{
		{[]string{"søby"}, false, `("søby"* OR ("soby"*))`},
		{[]string{"soby"}, false, `"soby"*`},
		{[]string{"søby", "kirke"}, false, `("søby" OR ("soby")) AND "kirke"*`},
		{[]string{"søby-kirke"}, false, `("søby-kirke"* OR ("soby" AND "kirke"*))`},
		{[]string{"soby-kirke"}, false, `("soby-kirke"* OR ("soby" AND "kirke"*))`},
		{[]string{"mary-ann"}, false, `("mary-ann"* OR ("mary" AND "ann"*))`},
		{[]string{"rock-and-roll"}, false, `("rock-and-roll"* OR ("rock" AND "and" AND "roll"*))`},
		{[]string{"montréal"}, false, `"montréal"*`},
		{[]string{"o'brien"}, false, `"obrien"*`},
	} {
		if got := buildMatchQuery(tt.tokens, tt.or); got != tt.want {
			t.Errorf("buildMatchQuery(%q) = %s, want %s", tt.tokens, got, tt.want)
		}
	}

	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{SourceTypeID: typeID, Title: "Søby Kirke register"})
	})
	if err != nil {
		t.Fatal(err)
	}
	for _, text := range []string{"Søby-Kirke", "Soby-Kirke", src.Ref} {
		hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: text})
		if err != nil {
			t.Fatal(err)
		}
		if len(hits) == 0 || hits[0].ID != uuidString(src.ID) {
			t.Fatalf("%q: want the Source first, got %+v", text, hits)
		}
	}
}

func TestSearchReadsTheFirstSixteenWords(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "a monograph")
	src, _, err := writes.Run(c, writes.Op{Action: "create_source", UserID: userID}, func(tx *database.Tx) (sources.Source, []rowchange.Change, error) {
		return sources.Create(tx, userID, sources.CreateInput{
			SourceTypeID: typeID,
			Title:        "Ilminster parish register",
		})
	})
	if err != nil {
		t.Fatal(err)
	}

	filler := func(n int) string { return strings.Repeat("qxv ", n) }
	tests := []struct {
		name  string
		text  string
		found bool
	}{
		{name: "the 16th word is read", text: filler(maxQueryWords-1) + "ilminster", found: true},
		{name: "the 17th word is not read", text: filler(maxQueryWords) + "ilminster", found: false},
		{name: "a word inside the first 512 characters is read", text: "ilminster " + strings.Repeat("q", 600), found: true},
		{name: "a word past the first 512 characters is not read", text: strings.Repeat("q", maxQueryChars) + " ilminster", found: false},
		{name: "the 512 characters are letters, not bytes", text: strings.Repeat("ø", maxQueryChars-10) + " ilminster", found: true},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: tt.text})
			if err != nil {
				t.Fatal(err)
			}
			found := false
			for _, h := range hits {
				if h.ID == uuidString(src.ID) {
					found = true
				}
			}
			if found != tt.found {
				t.Fatalf("found the Source = %v, want %v (hits %+v)", found, tt.found, hits)
			}
		})
	}
}

// longNoteParagraph is one paragraph of a long note; its last word is the one
// the long-Source tests and benchmarks search for.
const longNoteParagraph = "Le père Noël a mangé des crêpes à l'église de Saint-Étienne, puis la famille Robins est partie. "

// longSourceValues is a Source with a long note (noteRepeats paragraphs) and
// every other field filled, by field name.
func longSourceValues(noteRepeats int) map[string]string {
	return map[string]string{
		"title":       "Parish register of Sainte-Anne, Montréal",
		"ref":         "SRC-F4N2P",
		"description": strings.Repeat("Baptisms and burials. ", 14),
		"notes":       strings.Repeat(longNoteParagraph, noteRepeats),
		"metadata":    strings.Repeat("Repository: Archives nationales du Québec. ", 9),
		"filename":    "sainte-anne-register-1790.pdf",
	}
}

// fieldsOf is a candidate whose fields hold values, given by field name: each
// value is keyed with searchindex.MatchKey and read through its field's Column.
// Two fields of one part (a type's key and description) must hold one value.
func fieldsOf(tb testing.TB, spec KindSpec, values map[string]string) *docFields {
	tb.Helper()
	texts := map[searchindex.Column]string{}
	keys := map[searchindex.Column]string{}
	for _, f := range spec.Fields {
		v := values[f.Name]
		if prev, ok := texts[f.Column]; ok && prev != v && v != "" && prev != "" {
			tb.Fatalf("fields of %s read %s with different values %q and %q", spec.Kind, f.Column, prev, v)
		}
		if v == "" {
			continue
		}
		texts[f.Column] = v
		if k := searchindex.MatchKey(v); k != "" {
			keys[f.Column] = k
		}
	}
	return &docFields{keys: keys, split: func() map[searchindex.Column]string { return texts }}
}

// TestRegistryFieldsNameAColumn: every field of every kind reads a part of the
// search document, so a new kind that names none fails here and not in ranking.
func TestRegistryFieldsNameAColumn(t *testing.T) {
	columns := searchindex.ColumnTexts("", "", "", "")
	if len(columns) != 6 {
		t.Fatalf("ColumnTexts names %d parts, want 6", len(columns))
	}
	for _, spec := range Registry {
		for _, f := range spec.Fields {
			if _, ok := columns[f.Column]; !ok {
				t.Errorf("%s field %s names column %q, which is not a part of a document", spec.Kind, f.Name, f.Column)
			}
		}
	}
}

// TestRankingReadsTextOnlyForAKindKey: ranking splits a candidate's text only
// when a kind key needs a word start, and the match is the one the text gave.
func TestRankingReadsTextOnlyForAKindKey(t *testing.T) {
	spec, _ := kindSpec(KindSource)
	values := longSourceValues(21)
	tests := []struct {
		name     string
		tokens   []string
		kindWord []bool
		splits   int64
		want     fieldMatch
	}{
		{"a plain word", []string{"robins"}, nil, 0, fieldMatch{share: 1, role: RoleBody, cover: 0.0038095238095238095}},
		{"a kind word no field holds", []string{"robins", "event"}, []bool{false, true}, 0, fieldMatch{share: 0.5, role: RoleBody, cover: 0.0038095238095238095}},
		{"a kind word a field holds", []string{"robins", "famille"}, []bool{false, true}, 1, fieldMatch{share: 1, role: RoleBody, cover: 0.008253968253968255}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			df := fieldsOf(t, spec, values)
			q := newQueryTokens(tt.tokens, tt.kindWord)
			var m fieldMatch
			var field MatchField
			if n := TextsSplit.During(func() { m, field = matchFields(spec, df, q) }); n != tt.splits {
				t.Fatalf("%d texts split, want %d", n, tt.splits)
			}
			if m != tt.want || field.Name != "notes" {
				t.Fatalf("match %+v field %q, want %+v field notes", m, field.Name, tt.want)
			}
		})
	}
}

// TestSearchSplitsOnlyThePage: a whole Search splits the text of the hits on
// the page and no other candidate's.
func TestSearchSplitsOnlyThePage(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	const limit = 5
	for i := 0; i < limit+5; i++ {
		addSource(t, c, userID, typeID, fmt.Sprintf("Parish letters %02d", i), "", "The Robins family of Ilminster")
	}
	var hits []Hit
	n := TextsSplit.During(func() {
		var err error
		hits, err = DefaultEngine().Search(context.Background(), c, Query{Text: "robins", Limit: limit})
		if err != nil {
			t.Error(err)
		}
	})
	if len(hits) != limit || n != int64(len(hits)) {
		t.Fatalf("%d hits, %d texts split, want %d of each", len(hits), n, limit)
	}
}

// TestFieldKeysFollowNoteEdits: a note's create, edit and delete rewrite the
// Source's stored keys as a rebuild would, and search finds the note's words.
func TestFieldKeysFollowNoteEdits(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src := addSource(t, c, userID, typeID, "Parish register", "", "")
	byNotes := func(word string) bool {
		t.Helper()
		hits, err := DefaultEngine().Search(context.Background(), c, Query{Text: word})
		if err != nil {
			t.Fatal(err)
		}
		return len(hits) > 0 && hits[0].ID == uuidString(src.ID) && hits[0].MatchReason == "notes"
	}
	note, _, err := writes.Run(c, writes.Op{Action: "create_source_note", UserID: userID}, func(tx *database.Tx) (sources.Note, []rowchange.Change, error) {
		return sources.AddNote(tx, userID, src.ID, "Québec register")
	})
	if err != nil {
		t.Fatal(err)
	}
	searchindextest.AssertDocsMatchRebuild(t, c)
	if !byNotes("quebec") {
		t.Fatal("quebec: want the Source by its notes after the note is added")
	}
	if _, err := writes.RunChanges(c, writes.Op{Action: "update_source_note", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return sources.UpdateNote(tx, userID, note.ID, "Søby Kirke")
	}); err != nil {
		t.Fatal(err)
	}
	searchindextest.AssertDocsMatchRebuild(t, c)
	if byNotes("quebec") || !byNotes("soby") {
		t.Fatal("after the edit: want soby by notes and quebec not")
	}
	if _, err := writes.RunChanges(c, writes.Op{Action: "delete_source_note", UserID: userID}, func(tx *database.Tx) ([]rowchange.Change, error) {
		return sources.DeleteNote(tx, userID, note.ID)
	}); err != nil {
		t.Fatal(err)
	}
	searchindextest.AssertDocsMatchRebuild(t, c)
	if byNotes("quebec") || byNotes("soby") {
		t.Fatal("after the delete: want neither word found by notes")
	}
}

// TestEnsureCatalogFillsFieldKeys: a catalog at an older projection version has no
// stored keys; opening it rebuilds every document with them.
func TestEnsureCatalogFillsFieldKeys(t *testing.T) {
	c, err := database.Create(t.TempDir(), "t.provenencia")
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	userID := seedUser(t, c)
	typeID := seedType(t, c, "Book", "")
	src := addSource(t, c, userID, typeID, "Søby Kirke register", "", "Québec")
	db, err := c.DB()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(`UPDATE catalog_search_docs SET field_keys = ''`); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.SetProjectionVersion(db, 18); err != nil {
		t.Fatal(err)
	}
	if err := searchindex.EnsureCatalog(c); err != nil {
		t.Fatal(err)
	}
	if v, err := searchindex.ProjectionVersionStored(db); err != nil || v != 19 {
		t.Fatalf("projection version %d, %v; want 19", v, err)
	}
	var stored, title, ref, secondary, body string
	if err := db.QueryRow(`SELECT field_keys, title, ref, secondary, body FROM catalog_search_docs WHERE kind = ? AND entity_id = ?`,
		KindSource, uuidString(src.ID)).Scan(&stored, &title, &ref, &secondary, &body); err != nil {
		t.Fatal(err)
	}
	got := searchindex.FieldKeys(stored)
	want := map[searchindex.Column]string{}
	for col, text := range searchindex.ColumnTexts(title, ref, secondary, body) {
		if k := searchindex.MatchKey(text); k != "" {
			want[col] = k
		}
	}
	if len(got) == 0 || !maps.Equal(got, want) {
		t.Fatalf("field keys %v, want %v", got, want)
	}
}
