package depictionvalue

import (
	"bytes"
	"strings"
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/depictionvalue/depictionvaluetest"
)

func TestReadable(t *testing.T) {
	id := []byte("fedcba9876543210")
	offPage := strings.Replace(depictionvaluetest.Region, `"artifact_page":1`, `"artifact_page":9`, 1)
	tests := []struct {
		name       string
		image      []byte
		region     string
		media      string
		wantRegion string
		wantImage  bool
	}{
		{name: "both halves", image: id, region: depictionvaluetest.Region, media: "image/png", wantRegion: depictionvaluetest.Region, wantImage: true},
		{name: "off-page region", image: id, region: offPage, media: "image/png", wantRegion: "", wantImage: true},
		{name: "not a png", image: id, region: depictionvaluetest.Region, media: "image/jpeg", wantRegion: depictionvaluetest.Region, wantImage: false},
		{name: "empty image id", image: nil, region: depictionvaluetest.Region, media: "image/png", wantRegion: depictionvaluetest.Region, wantImage: false},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := Readable(Value{RegionJSON: tt.region, ImageFileID: tt.image}, depictionvaluetest.Locator, tt.media)
			if got.RegionJSON != tt.wantRegion {
				t.Fatalf("region %q", got.RegionJSON)
			}
			if (len(got.ImageFileID) > 0) != tt.wantImage {
				t.Fatalf("image %x", got.ImageFileID)
			}
		})
	}
	t.Run("ReadableImage", func(t *testing.T) {
		if got := ReadableImage(id, "image/png"); !bytes.Equal(got, id) {
			t.Fatalf("got %x", got)
		}
		if got := ReadableImage(nil, "image/png"); got != nil {
			t.Fatalf("got %x", got)
		}
	})
}

func TestWholeView(t *testing.T) {
	tests := []struct {
		name     string
		region   string
		media    string
		page     int
		wantPage int
		want     bool
	}{
		{name: "png", region: depictionvaluetest.Region, media: "image/png", want: true},
		{name: "jpeg with a cited page", region: depictionvaluetest.Region, media: "image/jpeg", page: 1, want: true},
		{name: "pdf page 12", region: depictionvaluetest.Region, media: "application/pdf", page: 12, wantPage: 12, want: true},
		{name: "pdf no page", region: depictionvaluetest.Region, media: "application/pdf", page: 0},
		{name: "text", region: depictionvaluetest.Region, media: "text/plain", page: 1},
		{name: "empty region pdf", region: "", media: "application/pdf", page: 1},
		{name: "no media type", region: depictionvaluetest.Region, media: "", page: 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			page, got := WholeView(tt.region, tt.media, tt.page)
			if got != tt.want || page != tt.wantPage {
				t.Fatalf("WholeView(%q, %q, %d) = (%d, %v)", tt.region, tt.media, tt.page, page, got)
			}
		})
	}
}
