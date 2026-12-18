package valuecodec

import (
	"reflect"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/api/proto/engine"
	"github.com/Jake-Robins-Studios/provenencia/core/datevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue"
	"github.com/Jake-Robins-Studios/provenencia/core/namevalue"
	"github.com/Jake-Robins-Studios/provenencia/core/propertymeta"
)

func ip(n int) *int { return &n }

func TestDateRoundTrip(t *testing.T) {
	for _, v := range []datevalue.Value{
		{Kind: datevalue.KindPoint, Calendar: "gregorian", StartYear: ip(1985), StartMonth: ip(5)},
		{Kind: datevalue.KindPoint, Qualifier: "ABT", Calendar: "gregorian", StartYear: ip(1817), StartMonth: ip(0), StartDay: ip(14)},
		{Kind: datevalue.KindRange, Calendar: "gregorian", StartYear: ip(1850), EndYear: ip(1860), EndMonth: ip(12),
			StartHour: ip(9), StartMinute: ip(30), StartSecond: ip(1), StartMillisecond: ip(250), StartTZ: "EST", EndTZ: "UTC"},
		{Kind: datevalue.KindPoint, Phrase: "the winter after the fire"},
	} {
		b, err := MarshalDate(v)
		if err != nil {
			t.Fatal(err)
		}
		got, err := UnmarshalDate(b)
		if err != nil {
			t.Fatal(err)
		}
		if !reflect.DeepEqual(got, v) {
			t.Fatalf("round trip\n got %+v\nwant %+v", got, v)
		}
	}
}

func TestNameRoundTrip(t *testing.T) {
	v := namevalue.Value{Form: "James Robins", Parts: []namevalue.Part{
		{Idx: 0, Value: "James", Type: namevalue.PartTypeGiven},
		{Idx: 1, Value: "Robins", Type: namevalue.PartTypeSurname},
		{Idx: 2, Value: "Jr", Type: ""},
	}}
	b, err := MarshalName(v)
	if err != nil {
		t.Fatal(err)
	}
	got, err := UnmarshalName(b)
	if err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(got, v) {
		t.Fatalf("round trip\n got %+v\nwant %+v", got, v)
	}
	if _, err := UnmarshalName([]byte{0xff, 0xff}); err == nil {
		t.Fatal("garbage decoded")
	}
}

func TestOptionalDateFromProto(t *testing.T) {
	if got := OptionalDateFromProto(nil); got != nil {
		t.Fatalf("nil input = %v, want nil", got)
	}
	if got := OptionalDateFromProto(&engine.DateValueInput{Kind: "  "}); got != nil {
		t.Fatalf("blank kind = %v, want nil", got)
	}
	y := int32(1900)
	got := OptionalDateFromProto(&engine.DateValueInput{Kind: "point", StartYear: &y})
	if got == nil || got.StartYear == nil || *got.StartYear != 1900 {
		t.Fatalf("point 1900 = %+v", got)
	}
}

func TestSlotsRoundTrip(t *testing.T) {
	id := func(b byte) []byte {
		out := make([]byte, 16)
		for i := range out {
			out[i] = b
		}
		return out
	}
	date := &datevalue.Value{Kind: "point", StartYear: ip(1885), StartMonth: ip(5)}
	name := &namevalue.Value{Form: "James Robins", Parts: []namevalue.Part{
		{Value: "James", Type: "given"}, {Value: "Robins", Type: "surname", Idx: 1},
	}}
	cases := []struct {
		name string
		in   propertymeta.Slots
	}{
		{"term", propertymeta.Slots{TermID: id(1)}},
		{"entity", propertymeta.Slots{EntityID: id(2)}},
		{"date", propertymeta.Slots{Date: date}},
		{"name", propertymeta.Slots{Name: name}},
		{"depiction", propertymeta.Slots{Depiction: &depictionvalue.Value{ImageFileID: id(3)}}},
		{"all", propertymeta.Slots{TermID: id(1), EntityID: id(2), Date: date, Name: name,
			Depiction: &depictionvalue.Value{ImageFileID: id(3)}}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			stored, err := EncodeSlots(tc.in)
			if err != nil {
				t.Fatal(err)
			}
			back, err := DecodeSlots(stored)
			if err != nil {
				t.Fatal(err)
			}
			again, err := EncodeSlots(back)
			if err != nil {
				t.Fatal(err)
			}
			if !stored.Equal(again) {
				t.Errorf("encode, decode, encode changed the slots: %+v then %+v", stored, again)
			}
			if tc.name != "all" {
				return
			}
			sv := reflect.ValueOf(stored)
			for i := 0; i < sv.NumField(); i++ {
				if sv.Field(i).Len() == 0 {
					t.Errorf("StoredSlots.%s is empty after encoding every slot", sv.Type().Field(i).Name)
				}
			}
			dv := reflect.ValueOf(back)
			for i := 0; i < dv.NumField(); i++ {
				if dv.Field(i).IsZero() {
					t.Errorf("Slots.%s is empty after decoding every slot", dv.Type().Field(i).Name)
				}
			}
		})
	}

	zero, err := EncodeSlots(propertymeta.Slots{})
	if err != nil {
		t.Fatal(err)
	}
	zv := reflect.ValueOf(zero)
	for i := 0; i < zv.NumField(); i++ {
		if !zv.Field(i).IsNil() {
			t.Errorf("zero Slots encodes StoredSlots.%s non-nil", zv.Type().Field(i).Name)
		}
	}

	stored, err := EncodeSlots(propertymeta.Slots{Depiction: &depictionvalue.Value{
		ID: id(9), RegionJSON: `{"x":1}`, ImageFileID: id(3),
	}})
	if err != nil {
		t.Fatal(err)
	}
	if !stored.Equal(propertymeta.StoredSlots{ImageFileID: id(3)}) {
		t.Errorf("a depiction with an id and a region stores %+v, want its image id only", stored)
	}

	if _, err := DecodeSlots(propertymeta.StoredSlots{Date: []byte{0xff}}); err == nil {
		t.Error("DecodeSlots accepted a malformed date")
	}
}
