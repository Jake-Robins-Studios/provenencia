package conclusionsummaries

import (
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"

	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
)

// PlaceRelationshipKind is how a related Place appears on a Place detail.
const (
	RelPartOf      = "part_of"
	RelContains    = "contains"
	RelPredecessor = "predecessor"
	RelSuccessor   = "successor"
)

// PlaceRelationship is one related Place for a detail section (S9-40).
type PlaceRelationship struct {
	Entity    canonicalentities.Entity
	Title     string
	Kind      string
	StartDate *datevalue.Value // membership span, or the other place's period
	EndDate   *datevalue.Value
}

// PlaceSummary is one Place as a row. Names are the kept toponyms in rank
// order (a multi-valued Property: Montréal and Montreal are both names).
// StartDate / EndDate are the Place's period. Parents is today's hierarchical
// chain (nearest first); ParentsAreCandidates is true when several parents
// hold at once (join with "or"). Kind stays empty (place_nature deferred).
// PartOf / Contains / Predecessors / Successors are filled only for detail
// (AttachPlaceRelationships); list summaries leave them empty.
type PlaceSummary struct {
	Entity               canonicalentities.Entity
	Names                []string
	StartDate            *datevalue.Value
	EndDate              *datevalue.Value
	Kind                 string
	Parents              []string
	ParentsAreCandidates bool
	PartOf               []PlaceRelationship
	Contains             []PlaceRelationship
	Predecessors         []PlaceRelationship
	Successors           []PlaceRelationship
	// PictureImageFileID is the image of the picture the Place leads with;
	// nil when none. Preferred when set and in the gallery, else earliest.
	PictureImageFileID []byte
	// Updated is the handle's latest canonical_entity revision and its time.
	// Filled by List only; zero means none.
	Updated effects.Activity
	// ListKey is the key the row's list sorts by. The list reads fill it onto
	// the rows they return, after composing; the finished rows never hold it.
	ListKey ListKey
}

// TodayDate is a Gregorian point for "today's chain" on Place rows.
func TodayDate() datevalue.Value {
	now := time.Now()
	y, m, d := now.Date()
	month, day := int(m), d
	return datevalue.Value{
		Kind: datevalue.KindPoint, Calendar: "gregorian",
		StartYear: &y, StartMonth: &month, StartDay: &day,
	}
}

// PrimaryKind is vocabkey.Place.
func (t PlaceSummary) PrimaryKind() string { return vocabkey.Place }

// LeadPicture is the image File of the picture the Place leads with.
func (t PlaceSummary) LeadPicture() []byte { return t.PictureImageFileID }

// EntityID is the raw id of the entity the row summarizes.
func (t PlaceSummary) EntityID() []byte { return t.Entity.ID }

// TitleSource is name when the place has a toponym, else label or ref.
func (t PlaceSummary) TitleSource() conclusiontitle.Source {
	return keptNamesTitleSource(t.Names, t.Entity.Label)
}

// RowListKey is the row's ListKey.
func (t PlaceSummary) RowListKey() ListKey { return t.ListKey }

// withList returns the row with its list-only fields set.
func (t PlaceSummary) withList(key ListKey, updated effects.Activity) PlaceSummary {
	t.ListKey, t.Updated = key, updated
	return t
}

func (t PlaceSummary) isRow() {}
