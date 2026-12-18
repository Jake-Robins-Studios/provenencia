// Package valuecodec converts structured DateValues and NameValues to and
// from their protobuf messages (DateValueInput / NameValueInput in
// engine.proto). The FFI handlers use it at the client boundary; the
// auto-reconciler cache uses the Marshal / Unmarshal pairs to store whole
// values without decoding them in SQL (deployment-plan Spike 9, Q12). It is
// also the codec between a value's slots in their stored form
// (propertymeta.StoredSlots) and their decoded form (propertymeta.Slots):
// EncodeSlots and DecodeSlots.
package valuecodec

import (
	"strings"

	"google.golang.org/protobuf/proto"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
)

// DateToProto carries a DateValue's components into its message.
func DateToProto(v datevalue.Value) *engine.DateValueInput {
	return &engine.DateValueInput{
		Kind:             v.Kind,
		Qualifier:        v.Qualifier,
		Calendar:         v.Calendar,
		StartYear:        toInt32(v.StartYear),
		StartMonth:       toInt32(v.StartMonth),
		StartDay:         toInt32(v.StartDay),
		StartHour:        toInt32(v.StartHour),
		StartMinute:      toInt32(v.StartMinute),
		StartSecond:      toInt32(v.StartSecond),
		StartMillisecond: toInt32(v.StartMillisecond),
		StartTz:          v.StartTZ,
		EndYear:          toInt32(v.EndYear),
		EndMonth:         toInt32(v.EndMonth),
		EndDay:           toInt32(v.EndDay),
		EndHour:          toInt32(v.EndHour),
		EndMinute:        toInt32(v.EndMinute),
		EndSecond:        toInt32(v.EndSecond),
		EndMillisecond:   toInt32(v.EndMillisecond),
		EndTz:            v.EndTZ,
		Phrase:           v.Phrase,
	}
}

// OptionalDateFromProto reads a date a request may leave out: nil when d is
// nil or its kind is blank, which is how a client says "no date".
func OptionalDateFromProto(d *engine.DateValueInput) *datevalue.Value {
	if d == nil || strings.TrimSpace(d.GetKind()) == "" {
		return nil
	}
	v := DateFromProto(d)
	return &v
}

// DateFromProto is the inverse of DateToProto. Unset components stay nil
// (unknown, never zero).
func DateFromProto(d *engine.DateValueInput) datevalue.Value {
	return datevalue.Value{
		Kind:             d.GetKind(),
		Qualifier:        d.GetQualifier(),
		Calendar:         d.GetCalendar(),
		StartYear:        toInt(d.StartYear),
		StartMonth:       toInt(d.StartMonth),
		StartDay:         toInt(d.StartDay),
		StartHour:        toInt(d.StartHour),
		StartMinute:      toInt(d.StartMinute),
		StartSecond:      toInt(d.StartSecond),
		StartMillisecond: toInt(d.StartMillisecond),
		StartTZ:          d.GetStartTz(),
		EndYear:          toInt(d.EndYear),
		EndMonth:         toInt(d.EndMonth),
		EndDay:           toInt(d.EndDay),
		EndHour:          toInt(d.EndHour),
		EndMinute:        toInt(d.EndMinute),
		EndSecond:        toInt(d.EndSecond),
		EndMillisecond:   toInt(d.EndMillisecond),
		EndTZ:            d.GetEndTz(),
		Phrase:           d.GetPhrase(),
	}
}

// NameToProto carries a NameValue's form and ordered parts into its message.
func NameToProto(v namevalue.Value) *engine.NameValueInput {
	out := &engine.NameValueInput{Form: v.Form}
	for _, p := range v.Parts {
		out.Parts = append(out.Parts, &engine.NameValuePartInput{Value: p.Value, Type: p.Type})
	}
	return out
}

// NameFromProto is the inverse of NameToProto. Text is trimmed and parts are
// indexed in message order.
func NameFromProto(n *engine.NameValueInput) namevalue.Value {
	v := namevalue.Value{Form: strings.TrimSpace(n.GetForm())}
	for i, p := range n.GetParts() {
		v.Parts = append(v.Parts, namevalue.Part{
			Idx:   i,
			Value: strings.TrimSpace(p.GetValue()),
			Type:  strings.TrimSpace(p.GetType()),
		})
	}
	return v
}

// MarshalDate encodes a DateValue as its protobuf message bytes.
func MarshalDate(v datevalue.Value) ([]byte, error) { return proto.Marshal(DateToProto(v)) }

// UnmarshalDate decodes MarshalDate output.
func UnmarshalDate(b []byte) (datevalue.Value, error) {
	var d engine.DateValueInput
	if err := proto.Unmarshal(b, &d); err != nil {
		return datevalue.Value{}, err
	}
	return DateFromProto(&d), nil
}

// MarshalName encodes a NameValue as its protobuf message bytes.
func MarshalName(v namevalue.Value) ([]byte, error) { return proto.Marshal(NameToProto(v)) }

// UnmarshalName decodes MarshalName output.
func UnmarshalName(b []byte) (namevalue.Value, error) {
	var n engine.NameValueInput
	if err := proto.Unmarshal(b, &n); err != nil {
		return namevalue.Value{}, err
	}
	return NameFromProto(&n), nil
}

// EncodeSlots is the stored form of s: each id copied (empty reads as nil),
// the date and name as their bytes, and a depiction as its image File id.
func EncodeSlots(s propertymeta.Slots) (propertymeta.StoredSlots, error) {
	out := propertymeta.StoredSlots{
		TermID:   cloneID(s.TermID),
		EntityID: cloneID(s.EntityID),
	}
	if s.Date != nil {
		b, err := MarshalDate(*s.Date)
		if err != nil {
			return propertymeta.StoredSlots{}, err
		}
		out.Date = cloneID(b)
	}
	if s.Name != nil {
		b, err := MarshalName(*s.Name)
		if err != nil {
			return propertymeta.StoredSlots{}, err
		}
		out.Name = cloneID(b)
	}
	if s.Depiction != nil {
		out.ImageFileID = cloneID(s.Depiction.ImageFileID)
	}
	return out, nil
}

// DecodeSlots is the decoded form of s: each id copied (empty reads as nil),
// empty date or name bytes as a nil pointer, and an image File id as a
// depiction holding only that id. A malformed date or name is an error.
func DecodeSlots(s propertymeta.StoredSlots) (propertymeta.Slots, error) {
	out := propertymeta.Slots{
		TermID:   cloneID(s.TermID),
		EntityID: cloneID(s.EntityID),
	}
	if len(s.Date) > 0 {
		d, err := UnmarshalDate(s.Date)
		if err != nil {
			return propertymeta.Slots{}, err
		}
		out.Date = &d
	}
	if len(s.Name) > 0 {
		n, err := UnmarshalName(s.Name)
		if err != nil {
			return propertymeta.Slots{}, err
		}
		out.Name = &n
	}
	if len(s.ImageFileID) > 0 {
		out.Depiction = &depictionvalue.Value{ImageFileID: cloneID(s.ImageFileID)}
	}
	return out, nil
}

// cloneID copies b; an empty b reads as nil.
func cloneID(b []byte) []byte {
	if len(b) == 0 {
		return nil
	}
	return append([]byte(nil), b...)
}

func toInt32(p *int) *int32 {
	if p == nil {
		return nil
	}
	n := int32(*p)
	return &n
}

func toInt(p *int32) *int {
	if p == nil {
		return nil
	}
	n := int(*p)
	return &n
}
