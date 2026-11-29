// Package valuemark is the pure mark a value can carry beside its text: the
// researcher answered that the record does not give it (unknown), or took it
// from elsewhere (supplied). It imports no database package. Every store that
// keeps a mark settles it before it writes (Settle), and every read settles
// what it found, so a stored or returned pair always holds: never both, Unknown
// without a value, Supplied with one. The citation format engine
// (core/citationformat) prints a mark.
package valuemark

// Mark is a value's unknown and supplied facts. Neither is set for a value
// typed as the record gives it.
type Mark struct {
	// Unknown: the record does not give the value. It has no text.
	Unknown bool
	// Supplied: the value is not on the record. It has text.
	Supplied bool
}

// Settle is the mark a stored or returned pair holds for a value: a value that
// is there cannot be unknown (Unknown cleared), and a value that is not there
// cannot be supplied (Supplied cleared). Both set settle by the value. hasValue
// says whether the value has any text (or, for a date, any part).
func Settle(m Mark, hasValue bool) Mark {
	if hasValue {
		m.Unknown = false
	} else {
		m.Supplied = false
	}
	return m
}
