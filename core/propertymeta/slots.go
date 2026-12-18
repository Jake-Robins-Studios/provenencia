package propertymeta

import (
	"bytes"

	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
)

// StoredSlots is the term, entity, date, name and image slots of one value as
// the graph cache holds them: ids, and the date and name as valuecodec bytes.
// Every struct that carries a stored value embeds it beside Scalar, so a new
// slot adds its field here once.
type StoredSlots struct {
	TermID      []byte
	EntityID    []byte
	Date        []byte // valuecodec.MarshalDate
	Name        []byte // valuecodec.MarshalName
	ImageFileID []byte
}

// Equal reports whether two stored values hold the same slots. A nil and an
// empty slot are equal.
func (s StoredSlots) Equal(o StoredSlots) bool {
	return bytes.Equal(s.TermID, o.TermID) &&
		bytes.Equal(s.EntityID, o.EntityID) &&
		bytes.Equal(s.Date, o.Date) &&
		bytes.Equal(s.Name, o.Name) &&
		bytes.Equal(s.ImageFileID, o.ImageFileID)
}

// Slots is the same slots decoded (valuecodec.DecodeSlots): a date, a name
// and a depiction as their values, the term and the entity as ids.
type Slots struct {
	TermID   []byte
	EntityID []byte // the subject's accepted handle, when the loader resolved one
	Date     *datevalue.Value
	Name     *namevalue.Value
	// Depiction is the depiction_values row, read through
	// depictionvalue.Readable; its ImageFileID is empty when the image is refused.
	// Decoded from the stored form alone (valuecodec.DecodeSlots) it holds only
	// ImageFileID; a record's full depiction comes from
	// graphcache.EvidenceObservation.Slots.
	Depiction *depictionvalue.Value
}

// Carries reports whether a value of valueType sets the field that type
// needs in the slot forms, where a subject is its resolved handle
// (EntityID); false for an unknown type. A reconciler candidate goes
// through autoreconcile.Carries, which reads the cited Subject.
func Carries(valueType string, s Scalar, slots Slots) bool {
	switch valueType {
	case ValueTypeText:
		return s.HasText
	case ValueTypeInteger:
		return s.HasInteger
	case ValueTypeBoolean:
		return s.HasBoolean
	case ValueTypeTerm:
		return len(slots.TermID) > 0
	case ValueTypeSubject:
		return len(slots.EntityID) > 0
	case ValueTypeName:
		return slots.Name != nil
	case ValueTypeDate:
		return slots.Date != nil
	case ValueTypeDepiction:
		return slots.Depiction != nil
	}
	return false
}
