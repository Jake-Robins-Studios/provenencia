package conclusionsummaries

import (
	"github.com/Jake-Robins-Studios/provenencia/core/conclusiontitle"
	"github.com/Jake-Robins-Studios/provenencia/core/database/canonicalentities"
	"github.com/Jake-Robins-Studios/provenencia/core/database/nameformats"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/valuecompare"
)

// ListKey is a row's place in a list's order: conclusiontitle.Key, the one key
// every order in this package sorts by. The list reads send it, so the app can
// place a re-read row.
type ListKey = conclusiontitle.Key

// TitleListKey is title order as a key: conclusiontitle.TitleKey.
func TitleListKey(title, ref string) ListKey {
	return conclusiontitle.TitleKey(title, ref)
}

// SortByTitle orders any titled row by the title the caller supplies (a Place
// row by its toponym, else its working label; a Source group by its title; a
// Person row by its sort title, which leaves honorifics out):
// conclusiontitle.SortByTitle, the one owner of title order. The app shows rows
// as given.
func SortByTitle[T any](rows []T, title func(T) string, ref func(T) string) {
	conclusiontitle.SortByTitle(rows, title, ref)
}

// SortByBirth orders people by birth date: dated first, earliest first, then by
// ref; the one owner of birth order. Each key is computed once, and rows with
// equal keys keep their order.
func SortByBirth[T any](rows []T, summary func(T) PersonSummary) {
	sortByDateKey(rows, func(row T) dateKey { return birthKeyOf(summary(row)) })
}

// SortByDating orders rows by the dating the caller supplies: earliest low end
// first, undated last. It is the one owner of dating order; rows with equal
// datings keep their order.
func SortByDating[T any](rows []T, dating func(T) valuecompare.Dating) {
	sortByDateKey(rows, func(row T) dateKey { return placeDating(dating(row)).key })
}

// PlacedBirth is a birth date placed once, to age many events by.
type PlacedBirth struct{ placed placedDate }

// PlaceBirth places a person's birth date; ok is false when it has no place.
func PlaceBirth(birth *datevalue.Value) (PlacedBirth, bool) {
	p, ok := datePlace(birth)
	return PlacedBirth{placed: p}, ok
}

// EventPlacing is where an event sits on a line of years and the age a person
// had at it: EventSpanAndAge's result. Span and Days are set when Dated; Age is
// set when Aged.
type EventPlacing struct {
	Span  TimelineSpan
	Days  valuecompare.Window
	Dated bool
	Age   AgeRange
	Aged  bool
}

// EventSpanAndAge is where h sits on a line of years and the age a person born
// on birth had at it, from one placing of the event's dating. The span runs
// from the dating's Low to its High, open on a side the dating leaves open (an
// as-of, a missing start or end); Dated is false when h is undated, so "dated"
// and "has a span" are one fact. Days is the days of the same dating as written
// (an ABT date is not widened; a BEF or AFT end is open on its side), the zero
// Window when h is not dated. Age is in whole years, as a range: Hi counts from the
// earliest birth day to the latest day of the event, Lo from the latest birth
// day to the earliest day of the event. Aged is false when hasBirth is false,
// when the event or the birth has no place, when any of the four ends is open
// (BEF, AFT, a one-sided range), or when the event is before the birth.
func EventSpanAndAge(h EventSummary, birth PlacedBirth, hasBirth bool) EventPlacing {
	ev := placeDating(h.Dating)
	placing := EventPlacing{Span: ev.span, Dated: ev.key.ok}
	if placing.Dated {
		placing.Days, _ = DatingWindow(h.Dating, 0)
	}
	if !hasBirth || !placing.Dated {
		return placing
	}
	b := birth.placed
	// The youngest is from the latest birth to the earliest event day; the
	// oldest from the earliest birth to the latest event day. A side is open
	// when either date leaves its end open.
	age := AgeRange{OpenLo: b.last.Open || ev.first.Open, OpenHi: b.first.Open || ev.last.Open}
	if age.OpenLo && age.OpenHi {
		return placing
	}
	if !age.OpenHi {
		if age.Hi = datevalue.CompletedYears(b.first.Lo, ev.last.Hi); age.Hi < 0 {
			return placing
		}
	}
	if !age.OpenLo {
		age.Lo = max(0, datevalue.CompletedYears(b.last.Hi, ev.first.Lo))
	}
	placing.Age, placing.Aged = age, true
	return placing
}

// DatingWindow is the days d covers: Low's first end to High's last end, each
// date read by valuecompare.AboutEnds at aboutUnits (0 reads it as written), an
// open end leaving that side open. A side with no date, or no place, borrows
// the other's, as the order and the span do. ok is false when d has no place
// or a widened date has none.
func DatingWindow(d valuecompare.Dating, aboutUnits int) (valuecompare.Window, bool) {
	low, high, ok := placedSides(d)
	if !ok {
		return valuecompare.Window{}, false
	}
	first, _, ok := valuecompare.AboutEnds(*low.value, aboutUnits)
	if !ok {
		return valuecompare.Window{}, false
	}
	_, last, ok := valuecompare.AboutEnds(*high.value, aboutUnits)
	if !ok {
		return valuecompare.Window{}, false
	}
	return valuecompare.EndsWindow(first, last), true
}

// PeriodWindow is the days a period covers, for a Place, a place link or a
// membership: an open side is open, a closed side is its date's AboutEnds
// bound at aboutUnits when the date places, else open, and an occurrence's high
// is its low. Unlike DatingWindow it borrows nothing: a side with a phrase for
// a date is open, not the other side's year. A dating with no kind is open on
// both sides.
func PeriodWindow(d valuecompare.Dating, aboutUnits int) valuecompare.Window {
	if d.Kind == valuecompare.DatingNone {
		return valuecompare.Always()
	}
	high := d.High
	if d.Kind == valuecompare.DatingOccurrence {
		high = d.Low
	}
	first, last := valuecompare.DateEnd{Open: true}, valuecompare.DateEnd{Open: true}
	if d.Low != nil && !d.OpenLow {
		if f, _, ok := valuecompare.AboutEnds(*d.Low, aboutUnits); ok {
			first = f
		}
	}
	if high != nil && !d.OpenHigh {
		if _, l, ok := valuecompare.AboutEnds(*high, aboutUnits); ok {
			last = l
		}
	}
	return valuecompare.EndsWindow(first, last)
}

// PeriodEnds is a dating's closed sides as recorded: Low unless the dating is
// open there, and High unless it is open there, a date that is only words
// included. An end an as-of outlives is no end, so it is nil here.
func PeriodEnds(d valuecompare.Dating) (start, end *datevalue.Value) {
	if !d.OpenLow {
		start = d.Low
	}
	if !d.OpenHigh {
		end = d.High
	}
	return start, end
}

// sortByDateKey orders rows by their date key: dated first, earliest first,
// then by ref. Each key is computed once, and rows with equal keys keep their
// order.
func sortByDateKey[T any](rows []T, key func(T) dateKey) {
	conclusiontitle.SortByKey(rows, func(row T) ListKey { return key(row).listKey() })
}

// personListKey is a Person row's place in the Persons list.
func personListKey(h PersonSummary, profile nameformats.Profile) ListKey {
	return TitleListKey(personSortKey(h, profile), h.Entity.Ref)
}

// placeListKey is a Place row's place in the Places list.
func placeListKey(h PlaceSummary) ListKey {
	return keptNamesListKey(h.Names, h.Entity)
}

// keptNamesListKey is the list key of a row titled by its kept names (a Place
// or an Organization): by its first name, else its working label, else last by
// its ref.
func keptNamesListKey(names []string, entity canonicalentities.Entity) ListKey {
	return TitleListKey(keptNamesTitle(names, entity), entity.Ref)
}

// organizationListKey is an Organization row's place in the Organizations list.
func organizationListKey(h OrganizationSummary) ListKey {
	return keptNamesListKey(h.Names, h.Entity)
}

// personSortKey is the Persons list order. A name with parts sorts by the
// profile's sorted order, undecorated (the row may add quotes and parentheses),
// without honorific prefixes: see nameformats.Profile.SortKey. A catalog with no
// default profile joins those parts in stored order. form is the transcription
// and is not a sort input: a name with no parts sorts by its working label.
func personSortKey(h PersonSummary, profile nameformats.Profile) string {
	if h.Name != nil {
		if key := profile.SortKey(*h.Name); key != "" {
			return key
		}
	}
	return conclusiontitle.Label(h.Entity.Label)
}

// keptNamesTitle is the title a row titled by its kept names sorts by: its
// first name, else its working label; "" for a row titled by its ref.
func keptNamesTitle(names []string, entity canonicalentities.Entity) string {
	return conclusiontitle.KeptNamesText(names, entity.Label)
}
