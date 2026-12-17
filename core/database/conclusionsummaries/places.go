package conclusionsummaries

import (
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
	"github.com/Jake-Robins-Studios/provenencia/core/vocabkey"

	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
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
	Entity canonicalentities.Entity
	Title  string
	Kind   string
	// Dating is the membership span (part_of, contains) or the other place's
	// period (succession).
	Dating valuecompare.Dating
}

// PlaceSummary is one Place as a row. Names are the kept toponyms in rank
// order (a multi-valued Property: Montréal and Montreal are both names).
// Dating is the Place's period, read through vocabkey's dating table (start,
// end and as-of dates), and DatingProperties the Properties behind it in the
// order the Period row shows them. Parents is today's hierarchical
// chain (nearest first); ParentsAreCandidates is true when several parents
// hold at once (join with "or"). Kind stays empty (place_nature deferred).
// PartOf / Contains / Predecessors / Successors are filled only for detail
// (AttachPlaceRelationships); list summaries leave them empty.
type PlaceSummary struct {
	RowHead
	Names                []string
	Dating               valuecompare.Dating
	DatingProperties     []DatingProperty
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

// TitleSource is name when the place has a toponym, else label or ref.
func (t PlaceSummary) TitleSource() conclusiontitle.Source {
	return keptNamesTitleSource(t.Names, t.Entity.Label)
}

// OwnTitleSource is TitleSource: a Place has no composed title.
func (t PlaceSummary) OwnTitleSource() conclusiontitle.Source { return t.TitleSource() }
